# PL/SQL unit testing

Backend tests use [utPLSQL v3](https://www.utplsql.org/) (tested with 3.2.3). Install steps are in `tooling-setup.md`.
This is the utPLSQL gate of `quality-gates.md`.

The tests live in `tests/plsql/ct_shipment_api_test.pks` / `.pkb` and cover `CT_SHIPMENT_API` and the route view:
valid creation, each rejection (same origin and destination, unknown site, value of 0 or less, past ETA, missing
carrier), filtered reads, valid and invalid site updates, and one route per shipment.

From SQLcl in the repository root, connected as the parsing schema, compile both files, then run the suite:

```sql
@tests/plsql/ct_shipment_api_test.pks
@tests/plsql/ct_shipment_api_test.pkb
set serveroutput on size unlimited
exec ut.run('ct_shipment_api_test')
```

A run that executes zero tests is a failure, not a pass. Tests roll back their own data.

One trap: a SQL macro cannot be called as a plain PL/SQL expression inside a test (`PLS-00905`). Select it from
`dual` into a variable first.
