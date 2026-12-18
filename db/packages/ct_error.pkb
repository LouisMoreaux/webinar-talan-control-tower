create or replace package body ct_error as

  c_generic_message constant varchar2(200) := 'Something went wrong. Please try again, or contact your administrator if it continues.';

  function handle (p_error in apex_error.t_error) return apex_error.t_error_result is
    l_result apex_error.t_error_result;
    l_code   pls_integer;
  begin
    l_result := apex_error.init_error_result(p_error => p_error);

    if p_error.is_internal_error then
      -- Not a business error: keep the technical text out of the page, log it for the developer.
      if not p_error.is_common_runtime_error then
        apex_debug.error(
          p_message => 'Internal error: %s %s',
          p0        => p_error.ora_sqlerrm,
          p1        => p_error.error_backtrace);
        l_result.message         := c_generic_message;
        l_result.additional_info := null;
      end if;
    else
      l_result.display_location := case
                                     when l_result.display_location = apex_error.c_on_error_page
                                     then apex_error.c_inline_in_notification
                                     else l_result.display_location
                                   end;
      l_code := p_error.ora_sqlcode;
      if l_code between -20099 and -20000 then
        -- Message written for the business user by CT_SHIPMENT_API.
        l_result.message         := apex_error.get_first_ora_error_text(p_error => p_error);
        l_result.additional_info := null;
      elsif p_error.ora_sqlcode is not null then
        apex_debug.error(
          p_message => 'Database error: %s %s',
          p0        => p_error.ora_sqlerrm,
          p1        => p_error.error_backtrace);
        l_result.message         := c_generic_message;
        l_result.additional_info := null;
      end if;
    end if;

    return l_result;
  end handle;

end ct_error;
/
show errors
