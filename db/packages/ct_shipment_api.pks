create or replace package ct_shipment_api as
  -- Only write path for shipments and sites. Called by the app pages and the AI agent tools.
  -- Business rule violations raise ORA-20001 .. ORA-20010 with a message written for the business user.

  e_not_manager    exception;  pragma exception_init(e_not_manager,    -20001);
  e_unknown_site   exception;  pragma exception_init(e_unknown_site,   -20002);
  e_same_site      exception;  pragma exception_init(e_same_site,      -20003);
  e_invalid_value  exception;  pragma exception_init(e_invalid_value,  -20004);
  e_invalid_eta    exception;  pragma exception_init(e_invalid_eta,    -20005);
  e_missing_carrier exception; pragma exception_init(e_missing_carrier,-20006);
  e_invalid_site   exception;  pragma exception_init(e_invalid_site,   -20007);
  e_invalid_status exception;  pragma exception_init(e_invalid_status, -20008);

  -- True when there is no APEX app user (SQLcl, utPLSQL, scripts), else follows the "manager" authorization scheme.
  function is_manager return boolean;

  -- JSON array (clob) of shipments, newest reference first. Both filters optional.
  -- p_destination is a destination site name (exactly one site must match).
  function get_shipments (
    p_status      in varchar2 default null,
    p_destination in varchar2 default null
  ) return clob;

  -- JSON object for one shipment with site names, or {"found":false,"message":...}.
  function get_shipment (p_reference in varchar2) return clob;

  -- Validates, inserts with status ON_TIME, returns the new SHP-nnnn reference. Manager only, logged.
  function create_shipment (
    p_origin      in varchar2,
    p_destination in varchar2,
    p_value       in number,
    p_eta         in date,
    p_carrier     in varchar2
  ) return varchar2;

  -- Validates and updates one site. Manager only, logged. Sites are never created or deleted here.
  procedure update_site (
    p_site_id   in number,
    p_name      in varchar2,
    p_site_type in varchar2,
    p_country   in varchar2,
    p_latitude  in number,
    p_longitude in number
  );
end ct_shipment_api;
/
show errors
