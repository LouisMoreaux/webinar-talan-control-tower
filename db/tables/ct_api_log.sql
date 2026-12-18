-- CT_API_LOG: calls to CT_SHIPMENT_API write procedures and their outcomes (docs/data-model.md).
-- Re-runnable: skipped when the table exists.
create table if not exists ct_api_log (
  log_id     number generated always as identity primary key,
  action     varchar2(30)   not null,
  arguments  varchar2(4000),
  outcome    varchar2(20)   not null,
  message    varchar2(4000),
  created_by varchar2(255)  not null,
  created_on timestamp      default on null systimestamp not null,
  constraint ct_api_log_action_ck  check (action  in ('CREATE_SHIPMENT', 'UPDATE_SITE')),
  constraint ct_api_log_outcome_ck check (outcome in ('SUCCESS', 'BUSINESS_ERROR', 'TECHNICAL_ERROR'))
);
