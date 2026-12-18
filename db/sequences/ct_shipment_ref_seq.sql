-- Next number for SHP-nnnn references (used by the PL/SQL package). Sample data holds 1001..1032.
-- Re-runnable: skipped when the sequence exists.
create sequence if not exists ct_shipment_ref_seq start with 1033 increment by 1 nocache;
