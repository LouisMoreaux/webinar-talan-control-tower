create or replace package ct_shipment_api_test as
  -- utPLSQL tests for CT_SHIPMENT_API. Run: exec ut.run('ct_shipment_api_test')
  -- Every test works on two test sites created in beforeeach and rolled back by utPLSQL.
  -- CT_API_LOG rows are written in an autonomous transaction, so afterall removes the ones the tests made.

  --%suite(CT_SHIPMENT_API)
  --%rollback(auto)

  --%beforeeach
  procedure create_test_sites;

  --%afterall
  procedure remove_test_log_rows;

  --%test(create_shipment: valid input inserts an ON_TIME shipment and returns its reference)
  procedure create_valid;

  --%test(create_shipment: same origin and destination raises -20003)
  --%throws(-20003)
  procedure create_same_site;

  --%test(create_shipment: unknown origin site raises -20002)
  --%throws(-20002)
  procedure create_unknown_origin;

  --%test(create_shipment: unknown destination site raises -20002)
  --%throws(-20002)
  procedure create_unknown_destination;

  --%test(create_shipment: negative value raises -20004)
  --%throws(-20004)
  procedure create_negative_value;

  --%test(create_shipment: zero value raises -20004)
  --%throws(-20004)
  procedure create_zero_value;

  --%test(create_shipment: past ETA raises -20005)
  --%throws(-20005)
  procedure create_past_eta;

  --%test(create_shipment: ETA today raises -20005)
  --%throws(-20005)
  procedure create_today_eta;

  --%test(create_shipment: missing carrier raises -20006)
  --%throws(-20006)
  procedure create_missing_carrier;

  --%test(create_shipment: a rejected call inserts no shipment but is logged)
  procedure create_rejected_is_logged;

  --%test(update_site: valid update changes the site and logs SUCCESS)
  procedure update_site_valid;

  --%test(update_site: unknown site id raises -20007)
  --%throws(-20007)
  procedure update_site_unknown_id;

  --%test(update_site: invalid site type raises -20007 and leaves the site unchanged)
  procedure update_site_invalid_type;

  --%test(update_site: latitude out of range raises -20007)
  --%throws(-20007)
  procedure update_site_invalid_latitude;

  --%test(update_site: name used by another site raises -20007)
  --%throws(-20007)
  procedure update_site_duplicate_name;

  --%test(get_shipments: filter by destination returns only that destination)
  procedure get_shipments_by_destination;

  --%test(get_shipments: filter by status and destination returns only matching rows)
  procedure get_shipments_by_status;

  --%test(get_shipments: no match returns an empty JSON array)
  procedure get_shipments_no_match;

  --%test(get_shipments: unknown status raises -20008)
  --%throws(-20008)
  procedure get_shipments_unknown_status;

  --%test(get_shipments: unknown destination raises -20002)
  --%throws(-20002)
  procedure get_shipments_unknown_destination;
end ct_shipment_api_test;
/
show errors
