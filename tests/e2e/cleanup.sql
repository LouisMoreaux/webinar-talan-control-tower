-- Removes the shipments created by the Playwright tests (carrier E2E-TEST). Re-runnable.
delete from shipments where carrier = 'E2E-TEST';
commit;
