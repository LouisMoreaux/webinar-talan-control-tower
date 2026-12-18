-- Control Tower database install. Re-runnable. Run from any directory: @<abs path>/db/install.sql
-- Order: tables, sequences, views, packages, data.
set define off
set serveroutput on

prompt == tables
@@tables/sites.sql
@@tables/shipments.sql
@@tables/ct_api_log.sql

prompt == sequences
@@sequences/ct_shipment_ref_seq.sql

prompt == views
@@views/ct_site_status_v.sql
@@views/ct_shipment_routes_v.sql

prompt == packages
@@packages/ct_shipment_api.pks
@@packages/ct_shipment_api.pkb
@@packages/ct_error.pks
@@packages/ct_error.pkb

prompt == data
@@data/sample_data.sql
