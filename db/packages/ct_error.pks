create or replace package ct_error as
  -- APEX error handling function (application attribute "Error Handling Function": CT_ERROR.HANDLE).
  -- Business rule errors (ORA-20001 .. ORA-20099 from CT_SHIPMENT_API) show their message to the user.
  -- Every other internal error is logged to the APEX debug log and replaced by a generic message.
  function handle (p_error in apex_error.t_error) return apex_error.t_error_result;
end ct_error;
/
show errors
