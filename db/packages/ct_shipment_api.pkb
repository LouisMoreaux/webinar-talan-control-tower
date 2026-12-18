create or replace package body ct_shipment_api as

  c_action_create constant varchar2(30) := 'CREATE_SHIPMENT';
  c_action_site   constant varchar2(30) := 'UPDATE_SITE';

  subtype t_input is varchar2(4000);  -- raw user input, longer than any column so length checks give a message

  ---------------------------------------------------------------------------
  -- Private helpers
  ---------------------------------------------------------------------------

  function current_user_name return varchar2 is
  begin
    return coalesce(sys_context('APEX$SESSION', 'APP_USER'), user);
  end current_user_name;

  -- Autonomous, so a rejected call stays logged after the caller rolls back.
  procedure log_call (
    p_action    in varchar2,
    p_arguments in varchar2,
    p_outcome   in varchar2,
    p_message   in varchar2
  ) is
    pragma autonomous_transaction;
    l_user ct_api_log.created_by%type;
  begin
    l_user := current_user_name;
    insert into ct_api_log (action, arguments, outcome, message, created_by)
    values (p_action, substrb(p_arguments, 1, 4000), p_outcome, substrb(p_message, 1, 4000), l_user);
    commit;
  exception
    when others then
      rollback;  -- logging must never break the call
  end log_call;

  procedure require_manager is
  begin
    if not is_manager then
      raise_application_error(-20001, 'Only managers can create shipments or edit sites.');
    end if;
  end require_manager;

  -- Exactly one site by name. An exact match (case-insensitive, trimmed) wins; otherwise the name
  -- must be contained in exactly one site name, so "Hamburg" finds "Port of Hamburg".
  function resolve_site (p_name in varchar2, p_label in varchar2) return number is
    l_name  t_input;
    l_count pls_integer;
    l_id    sites.site_id%type;
    l_names varchar2(1000);
  begin
    l_name := trim(p_name);
    if l_name is null then
      raise_application_error(-20002, 'Please enter the ' || p_label || ' site.');
    end if;
    select count(*), max(site_id)
      into l_count, l_id
      from sites
     where upper(name) = upper(l_name);
    if l_count <> 1 then
      select count(*), max(site_id), substr(listagg(name, ', ') within group (order by name), 1, 1000)
        into l_count, l_id, l_names
        from sites
       where instr(upper(name), upper(l_name)) > 0;
    end if;
    if l_count = 0 then
      raise_application_error(-20002, 'The ' || p_label || ' site "' || substr(l_name, 1, 100)
        || '" is not in the system. Choose an existing site.');
    elsif l_count > 1 then
      raise_application_error(-20002, 'More than one site matches "' || substr(l_name, 1, 100)
        || '": ' || substr(l_names, 1, 300) || '. Please use the exact site name.');
    end if;
    return l_id;
  end resolve_site;

  ---------------------------------------------------------------------------
  -- Public API
  ---------------------------------------------------------------------------

  function is_manager return boolean is
    l_result boolean;
  begin
    if sys_context('APEX$SESSION', 'APP_USER') is null then
      l_result := true;  -- no APEX user: caller already has database access to the schema
    else
      l_result := apex_authorization.is_authorized(p_authorization_name => 'manager');
    end if;
    return l_result;
  end is_manager;

  function get_shipments (
    p_status      in varchar2 default null,
    p_destination in varchar2 default null
  ) return clob is
    l_status  shipments.status%type;
    l_dest_id sites.site_id%type;
    l_json    clob;
  begin
    l_status := upper(trim(p_status));
    if l_status is not null and l_status not in ('ON_TIME', 'DELAYED', 'CRITICAL', 'DELIVERED') then
      raise_application_error(-20008, 'Unknown status "' || substr(p_status, 1, 30)
        || '". Use ON_TIME, DELAYED, CRITICAL or DELIVERED.');
    end if;
    if trim(p_destination) is not null then
      l_dest_id := resolve_site(p_destination, 'destination');
    end if;

    select coalesce(
             json_arrayagg(
               json_object(
                 'reference'   value s.reference,
                 'origin'      value o.name,
                 'destination' value d.name,
                 'status'      value s.status,
                 'eta'         value to_char(s.eta, 'YYYY-MM-DD'),
                 'value'       value s.value_amount,
                 'carrier'     value s.carrier
                 returning clob)
               order by s.reference desc returning clob),
             to_clob('[]'))
      into l_json
      from shipments s
      join sites o on o.site_id = s.origin_site_id
      join sites d on d.site_id = s.destination_site_id
     where (l_status is null or s.status = l_status)
       and (l_dest_id is null or s.destination_site_id = l_dest_id);
    return l_json;
  end get_shipments;

  function get_shipment (p_reference in varchar2) return clob is
    l_json clob;
  begin
    select json_object(
             'found'       value 'true' format json,
             'reference'   value s.reference,
             'origin'      value o.name,
             'destination' value d.name,
             'status'      value s.status,
             'eta'         value to_char(s.eta, 'YYYY-MM-DD'),
             'value'       value s.value_amount,
             'carrier'     value s.carrier
             returning clob)
      into l_json
      from shipments s
      join sites o on o.site_id = s.origin_site_id
      join sites d on d.site_id = s.destination_site_id
     where s.reference = upper(trim(p_reference));
    return l_json;
  exception
    when no_data_found then
      select json_object('found' value 'false' format json,
                         'message' value 'No shipment found with that reference.' returning clob)
        into l_json
        from dual;
      return l_json;
  end get_shipment;

  function create_shipment (
    p_origin      in varchar2,
    p_destination in varchar2,
    p_value       in number,
    p_eta         in date,
    p_carrier     in varchar2
  ) return varchar2 is
    l_args      t_input;
    l_origin_id sites.site_id%type;
    l_dest_id   sites.site_id%type;
    l_carrier   t_input;
    l_reference shipments.reference%type;
  begin
    l_carrier := trim(p_carrier);
    l_args := 'origin=' || p_origin || '; destination=' || p_destination || '; value=' || p_value
           || '; eta=' || to_char(p_eta, 'YYYY-MM-DD') || '; carrier=' || p_carrier;

    require_manager;
    l_origin_id := resolve_site(p_origin, 'origin');
    l_dest_id   := resolve_site(p_destination, 'destination');
    if l_origin_id = l_dest_id then
      raise_application_error(-20003, 'Origin and destination must be different sites.');
    end if;
    if p_value is null or p_value <= 0 then
      raise_application_error(-20004, 'The value must be greater than 0.');
    end if;
    if p_value >= 1e10 or p_value <> round(p_value, 2) then
      raise_application_error(-20004, 'The value must be below 10,000,000,000 with at most 2 decimals.');
    end if;
    if p_eta is null or trunc(p_eta) <= trunc(sysdate) then
      raise_application_error(-20005, 'The ETA must be a date in the future.');
    end if;
    if l_carrier is null then
      raise_application_error(-20006, 'Please enter a carrier.');
    end if;
    if length(l_carrier) > 60 then
      raise_application_error(-20006, 'The carrier name can have at most 60 characters.');
    end if;

    l_reference := 'SHP-' || to_char(ct_shipment_ref_seq.nextval, 'FM0000');
    insert into shipments (reference, origin_site_id, destination_site_id, status, eta, value_amount, carrier)
    values (l_reference, l_origin_id, l_dest_id, 'ON_TIME', trunc(p_eta), p_value, l_carrier);

    log_call(c_action_create, l_args, 'SUCCESS', l_reference);
    return l_reference;
  exception
    when e_not_manager or e_unknown_site or e_same_site or e_invalid_value
         or e_invalid_eta or e_missing_carrier then
      log_call(c_action_create, l_args, 'BUSINESS_ERROR', sqlerrm);
      raise;
    when others then
      log_call(c_action_create, l_args, 'TECHNICAL_ERROR', sqlerrm || ' ' || dbms_utility.format_error_backtrace);
      raise_application_error(-20099, 'The shipment could not be created because of a technical problem. Please check the Shipments page before trying again.');
  end create_shipment;

  procedure update_site (
    p_site_id   in number,
    p_name      in varchar2,
    p_site_type in varchar2,
    p_country   in varchar2,
    p_latitude  in number,
    p_longitude in number
  ) is
    l_args    t_input;
    l_name    t_input;
    l_type    t_input;
    l_country t_input;
    l_dummy   sites.site_id%type;
  begin
    l_name    := trim(p_name);
    l_type    := upper(trim(p_site_type));
    l_country := trim(p_country);
    l_args := 'site_id=' || p_site_id || '; name=' || p_name || '; site_type=' || p_site_type
           || '; country=' || p_country || '; latitude=' || p_latitude || '; longitude=' || p_longitude;

    require_manager;

    begin
      select site_id into l_dummy from sites where site_id = p_site_id for update;
    exception
      when no_data_found then
        raise_application_error(-20007, 'This site does not exist. Sites cannot be created here.');
    end;
    if l_name is null then
      raise_application_error(-20007, 'The site name is required.');
    end if;
    if length(l_name) > 100 then
      raise_application_error(-20007, 'The site name can have at most 100 characters.');
    end if;
    <<check_duplicate_name>>
    begin
      select site_id into l_dummy
        from sites
       where upper(name) = upper(l_name) and site_id <> p_site_id
       fetch first 1 row only;
      raise_application_error(-20007, 'Another site is already named "' || substr(l_name, 1, 100) || '". Choose a different name.');
    exception
      when no_data_found then
        null;  -- no other site has this name
    end check_duplicate_name;
    if l_type is null or l_type not in ('PORT', 'WAREHOUSE') then
      raise_application_error(-20007, 'The site type must be PORT or WAREHOUSE.');
    end if;
    if l_country is null then
      raise_application_error(-20007, 'The country is required.');
    end if;
    if length(l_country) > 60 then
      raise_application_error(-20007, 'The country can have at most 60 characters.');
    end if;
    if p_latitude is null or p_latitude not between -90 and 90 then
      raise_application_error(-20007, 'The latitude must be between -90 and 90.');
    end if;
    if p_longitude is null or p_longitude not between -180 and 180 then
      raise_application_error(-20007, 'The longitude must be between -180 and 180.');
    end if;

    update sites
       set name = l_name, site_type = l_type, country = l_country,
           latitude = p_latitude, longitude = p_longitude
     where site_id = p_site_id;

    log_call(c_action_site, l_args, 'SUCCESS', 'Site ' || p_site_id || ' updated');
  exception
    when e_not_manager or e_invalid_site then
      log_call(c_action_site, l_args, 'BUSINESS_ERROR', sqlerrm);
      raise;
    when others then
      log_call(c_action_site, l_args, 'TECHNICAL_ERROR', sqlerrm || ' ' || dbms_utility.format_error_backtrace);
      raise_application_error(-20099, 'The site could not be updated because of a technical problem. Please try again later.');
  end update_site;

end ct_shipment_api;
/
show errors
