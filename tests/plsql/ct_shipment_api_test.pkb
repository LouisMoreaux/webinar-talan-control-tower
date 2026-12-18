create or replace package body ct_shipment_api_test as

  c_origin   constant varchar2(100) := 'UT_TEST Origin';
  c_dest     constant varchar2(100) := 'UT_TEST Destination';
  c_other    constant varchar2(100) := 'UT_TEST Other';
  c_carrier  constant varchar2(60)  := 'UT_TEST Carrier';
  c_log_like constant varchar2(20)  := '%UT\_TEST%';

  g_origin_id sites.site_id%type;
  g_dest_id   sites.site_id%type;

  function days_ahead (p_days in number) return date is
  begin
    return trunc(sysdate) + p_days;
  end days_ahead;

  procedure add_site (p_name in varchar2, p_id out sites.site_id%type) is
  begin
    insert into sites (name, site_type, country, latitude, longitude)
    values (p_name, 'PORT', 'Testland', 10, 20)
    returning site_id into p_id;
  end add_site;

  procedure add_shipment (p_status in varchar2, p_suffix in varchar2) is
  begin
    insert into shipments (reference, origin_site_id, destination_site_id, status, eta, value_amount, carrier)
    values ('UT-' || p_suffix, g_origin_id, g_dest_id, p_status, trunc(sysdate) + 5, 100, c_carrier);
  end add_shipment;

  function log_count (p_outcome in varchar2) return number is
    l_count number;
  begin
    select count(*) into l_count
      from ct_api_log
     where outcome = p_outcome and arguments like c_log_like escape '\';
    return l_count;
  end log_count;

  procedure create_test_sites is
  begin
    add_site(c_origin, g_origin_id);
    add_site(c_dest, g_dest_id);
  end create_test_sites;

  procedure remove_test_log_rows is
    pragma autonomous_transaction;
  begin
    delete from ct_api_log where arguments like c_log_like escape '\';
    commit;
  end remove_test_log_rows;

  ---------------------------------------------------------------------------
  -- create_shipment
  ---------------------------------------------------------------------------

  procedure create_valid is
    l_ref    shipments.reference%type;
    l_row    shipments%rowtype;
    l_before number;
  begin
    l_before := log_count('SUCCESS');
    l_ref := ct_shipment_api.create_shipment(c_origin, c_dest, 1234.56, days_ahead(7), '  ' || c_carrier || ' ');
    ut.expect(l_ref).to_match('^SHP-[0-9]{4,}$');
    select * into l_row from shipments where reference = l_ref;
    ut.expect(l_row.origin_site_id).to_equal(g_origin_id);
    ut.expect(l_row.destination_site_id).to_equal(g_dest_id);
    ut.expect(l_row.status).to_equal('ON_TIME');
    ut.expect(l_row.value_amount).to_equal(1234.56);
    ut.expect(l_row.eta).to_equal(days_ahead(7));
    ut.expect(l_row.carrier).to_equal(c_carrier);  -- trimmed
    ut.expect(log_count('SUCCESS')).to_equal(l_before + 1);
  end create_valid;

  procedure create_same_site is
    l_ref shipments.reference%type;
  begin
    l_ref := ct_shipment_api.create_shipment(c_origin, c_origin, 100, days_ahead(7), c_carrier);
  end create_same_site;

  procedure create_unknown_origin is
    l_ref shipments.reference%type;
  begin
    l_ref := ct_shipment_api.create_shipment('UT_TEST Nowhere', c_dest, 100, days_ahead(7), c_carrier);
  end create_unknown_origin;

  procedure create_unknown_destination is
    l_ref shipments.reference%type;
  begin
    l_ref := ct_shipment_api.create_shipment(c_origin, 'UT_TEST Nowhere', 100, days_ahead(7), c_carrier);
  end create_unknown_destination;

  procedure create_negative_value is
    l_ref shipments.reference%type;
  begin
    l_ref := ct_shipment_api.create_shipment(c_origin, c_dest, -5, days_ahead(7), c_carrier);
  end create_negative_value;

  procedure create_zero_value is
    l_ref shipments.reference%type;
  begin
    l_ref := ct_shipment_api.create_shipment(c_origin, c_dest, 0, days_ahead(7), c_carrier);
  end create_zero_value;

  procedure create_past_eta is
    l_ref shipments.reference%type;
  begin
    l_ref := ct_shipment_api.create_shipment(c_origin, c_dest, 100, days_ahead(-3), c_carrier);
  end create_past_eta;

  procedure create_today_eta is
    l_ref shipments.reference%type;
  begin
    l_ref := ct_shipment_api.create_shipment(c_origin, c_dest, 100, trunc(sysdate), c_carrier);
  end create_today_eta;

  procedure create_missing_carrier is
    l_ref shipments.reference%type;
  begin
    l_ref := ct_shipment_api.create_shipment(c_origin, c_dest, 100, days_ahead(7), '   ');
  end create_missing_carrier;

  procedure create_rejected_is_logged is
    l_ref    shipments.reference%type;
    l_before number;
    l_count  number;
  begin
    l_before := log_count('BUSINESS_ERROR');
    begin
      l_ref := ct_shipment_api.create_shipment(c_origin, c_dest, -1, days_ahead(7), c_carrier);
    exception
      when ct_shipment_api.e_invalid_value then
        null;  -- expected
    end;
    select count(*) into l_count from shipments where carrier = c_carrier;
    ut.expect(l_count).to_equal(0);
    ut.expect(log_count('BUSINESS_ERROR')).to_equal(l_before + 1);
  end create_rejected_is_logged;

  ---------------------------------------------------------------------------
  -- update_site
  ---------------------------------------------------------------------------

  procedure update_site_valid is
    l_row    sites%rowtype;
    l_before number;
  begin
    l_before := log_count('SUCCESS');
    ct_shipment_api.update_site(g_origin_id, ' ' || c_other || ' ', 'warehouse', 'Utopia', 51.5, -0.12);
    select * into l_row from sites where site_id = g_origin_id;
    ut.expect(l_row.name).to_equal(c_other);  -- trimmed
    ut.expect(l_row.site_type).to_equal('WAREHOUSE');  -- upper-cased
    ut.expect(l_row.country).to_equal('Utopia');
    ut.expect(l_row.latitude).to_equal(51.5);
    ut.expect(l_row.longitude).to_equal(-0.12);
    ut.expect(log_count('SUCCESS')).to_equal(l_before + 1);
  end update_site_valid;

  procedure update_site_unknown_id is
  begin
    ct_shipment_api.update_site(-1, c_other, 'PORT', 'Utopia', 10, 20);
  end update_site_unknown_id;

  procedure update_site_invalid_type is
    l_type sites.site_type%type;
  begin
    begin
      ct_shipment_api.update_site(g_origin_id, c_other, 'AIRPORT', 'Utopia', 10, 20);
      ut.fail('Expected ORA-20007 for an invalid site type');
    exception
      when ct_shipment_api.e_invalid_site then
        null;  -- expected
    end;
    select site_type into l_type from sites where site_id = g_origin_id;
    ut.expect(l_type).to_equal('PORT');
  end update_site_invalid_type;

  procedure update_site_invalid_latitude is
  begin
    ct_shipment_api.update_site(g_origin_id, c_other, 'PORT', 'Utopia', 91, 20);
  end update_site_invalid_latitude;

  procedure update_site_duplicate_name is
  begin
    ct_shipment_api.update_site(g_origin_id, c_dest, 'PORT', 'Utopia', 10, 20);
  end update_site_duplicate_name;

  ---------------------------------------------------------------------------
  -- get_shipments
  ---------------------------------------------------------------------------

  procedure get_shipments_by_destination is
    l_json  clob;
    l_total number;
    l_other number;
  begin
    add_shipment('ON_TIME', '1');
    add_shipment('DELAYED', '2');
    add_shipment('CRITICAL', '3');
    l_json := ct_shipment_api.get_shipments(p_destination => c_dest);
    select count(*), count(case when destination <> c_dest then 1 end)
      into l_total, l_other
      from json_table(l_json, '$[*]' columns (destination varchar2(100) path '$.destination'));
    ut.expect(l_total).to_equal(3);
    ut.expect(l_other).to_equal(0);
  end get_shipments_by_destination;

  procedure get_shipments_by_status is
    l_json  clob;
    l_total number;
    l_ref   varchar2(20);
  begin
    add_shipment('ON_TIME', '1');
    add_shipment('DELAYED', '2');
    add_shipment('DELAYED', '3');
    l_json := ct_shipment_api.get_shipments(p_status => ' delayed ', p_destination => c_dest);
    select count(*), min(reference)
      into l_total, l_ref
      from json_table(l_json, '$[*]' columns (reference varchar2(20) path '$.reference',
                                              status    varchar2(20) path '$.status')) jt
     where status = 'DELAYED';
    ut.expect(l_total).to_equal(2);
    ut.expect(l_ref).to_equal('UT-2');
    -- newest reference first
    ut.expect(json_value(l_json, '$[0].reference')).to_equal('UT-3');
  end get_shipments_by_status;

  procedure get_shipments_no_match is
    l_json clob;
  begin
    l_json := ct_shipment_api.get_shipments(p_status => 'DELIVERED', p_destination => c_dest);
    ut.expect(l_json).to_equal(to_clob('[]'));
  end get_shipments_no_match;

  procedure get_shipments_unknown_status is
    l_json clob;
  begin
    l_json := ct_shipment_api.get_shipments(p_status => 'LOST');
  end get_shipments_unknown_status;

  procedure get_shipments_unknown_destination is
    l_json clob;
  begin
    l_json := ct_shipment_api.get_shipments(p_destination => 'UT_TEST Nowhere');
  end get_shipments_unknown_destination;

end ct_shipment_api_test;
/
show errors
