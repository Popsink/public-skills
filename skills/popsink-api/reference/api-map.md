# Popsink data-plane API — endpoint map

Snapshot of the endpoint inventory of data-plane release **2026.11.26**,
grouped by area, to find the right endpoint fast. It is **not** a contract:
every instance serves its own live schema at `$POPSINK_URL/api/openapi.json`
(browsable at `$POPSINK_URL/api/docs`), and an instance on an older or newer
release differs from this list. Confirm the path, parameters and body shape
there before issuing a request.

This map covers the endpoints an operator drives an instance with. It leaves
out the ones reserved for the deployment operator and the ones a worker calls
inward — they answer 403 to an API key, so they would only be noise here. The
live schema remains authoritative for everything.

**Credentials.** Connector configs are redacted on read: `GET /connectors/{id}`,
`/connectors/source-config` and `/connectors/target-config` replace inline
secrets with `"<redacted>"`. Never send a config you read back as-is in a
`PATCH`: send only the fields you mean to change.

All paths are relative to `$POPSINK_URL/api`. Trailing slashes are part of the
path. Everything except the auth exchange and the probes needs an
`Authorization: Bearer <token>` header.

## Authentication

| Endpoint | Purpose |
|---|---|
| `POST /auth/forgot-password` | Forgot password |
| `POST /auth/jwt/login` | Login |
| `POST /auth/jwt/login-from-api-key` | Login from api key |
| `POST /auth/jwt/logout` | Logout |
| `POST /auth/jwt/refresh` | Refresh |
| `POST /auth/register` | Register |
| `POST /auth/request-verify-token` | Request verify token |
| `POST /auth/reset-password` | Reset password |
| `POST /auth/verify` | Verify |

## Users and service accounts

| Endpoint | Purpose |
|---|---|
| `GET /users` | List users |
| `GET /users/me` | Get the current principal, including `active_env_id` |
| `PATCH /users/me` | Update the current principal — e.g. switch `active_env_id` |
| `POST /users/me/change-password` | Change password |
| `POST /users/me/service-account-token` | Mint a service-account token |
| `GET /users/{user_id}` | Get one user |
| `PATCH /users/{user_id}` | Update a user |
| `DELETE /users/{user_id}` | Delete a user |

## Deployment configuration

| Endpoint | Purpose |
|---|---|
| `GET /config/deployment` | Get deployment configuration |
| `GET /config/features` | Get feature flags |
| `GET /config/navigation` | Get organization/deployment switcher context |
| `POST /config/switch-deployment` | Switch to another deployment |

## Environment members

| Endpoint | Purpose |
|---|---|
| `GET /envs/members` | List members of the active environment |
| `GET /envs/members/me` | Get my membership in the active environment |
| `DELETE /envs/members/{member_id}` | Remove an environment member |

## Environment access requests

| Endpoint | Purpose |
|---|---|
| `GET /envs/requests/me` | List user env requests with details |
| `GET /envs/requests/{request_id}` | Get env request |
| `PATCH /envs/requests/{request_id}` | Update env request |
| `DELETE /envs/requests/{request_id}` | Delete env request |
| `GET /envs/{env_id}/requests` | List env requests |
| `POST /envs/{env_id}/requests` | Register an env request |

## Environments

| Endpoint | Purpose |
|---|---|
| `GET /envs/` | List environments |
| `POST /envs/` | Create an environment |
| `POST /envs/check-byok-credentials` | Check byok credentials |
| `GET /envs/filter-one` | Look up a single environment by filter |
| `GET /envs/{env_id}` | Get one environment |
| `PATCH /envs/{env_id}` | Update an environment |
| `DELETE /envs/{env_id}` | Delete an environment |

## Team access requests

| Endpoint | Purpose |
|---|---|
| `GET /teams/requests/me` | List user team requests with details |
| `POST /teams/{team_id}/request-membership` | Request to join a team |
| `GET /teams/{team_id}/requests` | List team requests |
| `POST /teams/{team_id}/requests` | Register a team request |
| `POST /teams/{team_id}/requests/bulk` | Register multiple team requests in one call |
| `GET /teams/{team_id}/requests/{request_id}` | Get a team request |
| `PATCH /teams/{team_id}/requests/{request_id}` | Update a team request |
| `DELETE /teams/{team_id}/requests/{request_id}` | Delete a team request |

## Team members

| Endpoint | Purpose |
|---|---|
| `GET /teams/{team_id}/members` | List team members |
| `POST /teams/{team_id}/members/bulk` | Add several team members at once |
| `GET /teams/{team_id}/members/me` | Get my membership in the team |
| `PATCH /teams/{team_id}/members/{member_id}` | Change a team member's role |
| `DELETE /teams/{team_id}/members/{member_id}` | Delete a team member |

## Teams

| Endpoint | Purpose |
|---|---|
| `GET /teams/` | List teams |
| `POST /teams/` | Create a team |
| `GET /teams/filter-one` | Look up a single team by filter |
| `GET /teams/{team_id}` | Get one team |
| `PATCH /teams/{team_id}` | Update a team |
| `DELETE /teams/{team_id}` | Delete a team |

## Connectors

| Endpoint | Purpose |
|---|---|
| `POST /connectors/` | Create connector |
| `GET /connectors/config-drift` | List the connectors running a configuration that has since been edited |
| `GET /connectors/filter-one` | Get Connector By Filter |
| `GET /connectors/image-drift` | List the connectors running a superseded worker image |
| `GET /connectors/source-config` | List source configurations |
| `GET /connectors/target-config` | List target configurations |
| `GET /connectors/{connector_id}` | Get connector by ID |
| `PATCH /connectors/{connector_id}` | Update connector |
| `DELETE /connectors/{connector_id}` | Delete connector |
| `POST /connectors/{connector_id}/cancel-incremental-load` | Cancel incremental load |
| `GET /connectors/{connector_id}/deletion-targets` | List the targets a connector deletion takes subscriptions from |
| `GET /connectors/{connector_id}/incremental-load-status` | Get incremental load status |
| `GET /connectors/{connector_id}/logs` | Get the current connector worker logs snapshot |
| `POST /connectors/{connector_id}/pause-incremental-load` | Pause incremental load |
| `POST /connectors/{connector_id}/rebalance` | Rebalance a target connector across its pods |
| `POST /connectors/{connector_id}/reset-source-offsets` | Erase a stopped source's stored read position |
| `POST /connectors/{connector_id}/restart` | Restart every pod of a connector |
| `POST /connectors/{connector_id}/resume-incremental-load` | Resume incremental load |
| `GET /connectors/{connector_id}/source-topics` | List source topics or tables |
| `POST /connectors/{connector_id}/start` | Start connector worker |
| `POST /connectors/{connector_id}/stop` | Stop connector worker |
| `POST /connectors/{connector_id}/time-precision-mode` | Switch an existing IBM i source to microseconds (environment admin) |
| `POST /connectors/{connector_id}/trigger-incremental-load` | Trigger incremental load |

## Topic inspection

| Endpoint | Purpose |
|---|---|
| `GET /datamodels/{datamodel_id}/kotatsu/messages` | Read recent messages from the datamodel topic |
| `GET /datamodels/{datamodel_id}/kotatsu/topic` | Get the datamodel topic metadata |

## Datamodels

| Endpoint | Purpose |
|---|---|
| `GET /datamodels/` | List datamodels |
| `GET /datamodels/count-status` | Count datamodels by status |
| `GET /datamodels/environment/monitoring-chart` | Environment daily metrics chart |
| `GET /datamodels/environment/monitoring-summary` | Environment monitoring summary |
| `GET /datamodels/primary-keys` | Export the primary keys of a whole catalog |
| `GET /datamodels/statuses` | Read the status of the given datamodels |
| `GET /datamodels/{datamodel_id}` | Get datamodel by id |
| `PATCH /datamodels/{datamodel_id}` | Update datamodel |
| `DELETE /datamodels/{datamodel_id}` | Delete datamodel |
| `GET /datamodels/{datamodel_id}/deletion-targets` | List the targets a datamodel deletion takes subscriptions from |
| `PATCH /datamodels/{datamodel_id}/error-table` | Update datamodel error table configuration |
| `POST /datamodels/{datamodel_id}/fetch-schema` | Trigger schema fetch |
| `GET /datamodels/{datamodel_id}/monitoring` | Get datamodel monitoring |
| `GET /datamodels/{datamodel_id}/primary-keys` | Primary keys of one table and of each of its deliveries |
| `POST /datamodels/{datamodel_id}/replay-source` | Re-read this datamodel's Kafka source topic from the beginning |
| `GET /datamodels/{datamodel_id}/schema` | Get datamodel schema |
| `POST /datamodels/{datamodel_id}/start` | Start datamodel |
| `POST /datamodels/{datamodel_id}/stop` | Stop datamodel |
| `GET /datamodels/{datamodel_id}/stream` | Poll recent Kafka records for a datamodel's topic |
| `POST /datamodels/{datamodel_id}/trigger-incremental-load` | Trigger incremental load for a single datamodel |

## Subscriptions

| Endpoint | Purpose |
|---|---|
| `GET /subscriptions/` | List subscriptions |
| `POST /subscriptions/` | Create a subscription |
| `GET /subscriptions/statuses` | Read the status of the given subscriptions |
| `POST /subscriptions/subscribe-all` | Create subscriptions for multiple targets |
| `POST /subscriptions/sync` | Synchronize subscriptions |
| `GET /subscriptions/topic-readiness` | Count the subscriptions whose Kafka topic does not exist |
| `GET /subscriptions/{subscription_id}` | Get subscription details |
| `PATCH /subscriptions/{subscription_id}` | Update a subscription |
| `DELETE /subscriptions/{subscription_id}` | Delete subscription |
| `GET /subscriptions/{subscription_id}/deletion-targets` | List the target a subscription deletion touches |
| `POST /subscriptions/{subscription_id}/pause` | Disable subscription from processing |
| `POST /subscriptions/{subscription_id}/rebuild-dynamic-table` | Rebuild the subscription's Snowflake dynamic table |
| `POST /subscriptions/{subscription_id}/replay` | Replay a subscription from the broker retention |
| `POST /subscriptions/{subscription_id}/start` | Enable subscription for processing |
| `GET /subscriptions/{subscription_id}/target-objects` | List the objects a deletion with target cleanup would drop |

## Pipelines

| Endpoint | Purpose |
|---|---|
| `GET /pipelines/` | List pipelines |
| `POST /pipelines/` | Create a new pipeline |
| `GET /pipelines/count-status` | Count pipelines by status |
| `GET /pipelines/filter-one` | Get pipeline details by filter |
| `GET /pipelines/status/all-non-draft` | List status of all non-draft pipelines |
| `GET /pipelines/{pipeline_id}` | Get pipeline details |
| `PATCH /pipelines/{pipeline_id}` | Update a pipeline |
| `DELETE /pipelines/{pipeline_id}` | Delete a pipeline |
| `GET /pipelines/{pipeline_id}/configuration` | Export pipeline configuration |
| `POST /pipelines/{pipeline_id}/configuration` | Import pipeline configuration |
| `GET /pipelines/{pipeline_id}/latency-informations` | Get pipeline latency informations |
| `GET /pipelines/{pipeline_id}/logs` | Get the current pipeline worker logs snapshot |
| `POST /pipelines/{pipeline_id}/pause` | Pause pipeline execution |
| `POST /pipelines/{pipeline_id}/replay` | Replay pipeline data |
| `POST /pipelines/{pipeline_id}/start` | Start pipeline execution |
| `GET /pipelines/{pipeline_id}/status` | Get pipeline status |
| `GET /pipelines/{pipeline_id}/subscriptions` | Get pipeline subscriptions |

## Backfills

| Endpoint | Purpose |
|---|---|
| `POST /backfills/` | Trigger a backfill |
| `GET /backfills/last` | When a pipeline was last backfilled |
| `POST /backfills/loadability` | Which sources can be backfilled into a target |
| `POST /backfills/preview` | Preview what a backfill would reload |
| `POST /backfills/preview-target-switch` | Preview what switching a pipeline's target would reload |
| `GET /backfills/status` | Read a source connector's backfill, or what a target receives from every source |
| `POST /backfills/{run_id}/cancel` | Cancel a whole backfill run |
| `POST /backfills/{run_id}/items/cancel` | Cancel or remove items from a backfill queue |
| `POST /backfills/{run_id}/reorder` | Reorder a backfill queue |

## Error tables

| Endpoint | Purpose |
|---|---|
| `POST /error-table/configure/{pipeline_id}/{target_id}` | Configure Error Table |
| `GET /error-table/error-tables` | List error table configurations |

## Monitoring events

| Endpoint | Purpose |
|---|---|
| `GET /events` | List a resource's monitoring events |

## Workers and metrics

| Endpoint | Purpose |
|---|---|
| `GET /workers/consumption-metrics` | List per-subscription consumption metrics since a given date |
| `GET /workers/consumption-metrics/daily` | Delivery counters per UTC day |
| `GET /workers/consumption-metrics/summary` | A subscription's lifetime delivery counters and current backlog |
| `GET /workers/production-metrics` | List CDC production metrics since a given date |
| `GET /workers/production-metrics/daily` | CDC events produced per UTC day |
| `GET /workers/resource/{resource_id}/status` | Get the current worker status snapshot for a resource |

## Scheduled tasks

| Endpoint | Purpose |
|---|---|
| `GET /tasks/` | List scheduled tasks |
| `POST /tasks/` | Create a scheduled task |
| `GET /tasks/{task_id}` | Get one task |
| `PATCH /tasks/{task_id}` | Update a task |
| `DELETE /tasks/{task_id}` | Delete a task |
| `POST /tasks/{task_id}/pause` | Pause a task |
| `POST /tasks/{task_id}/resume` | Resume a task |
| `GET /tasks/{task_id}/runs` | List a task's runs |
| `POST /tasks/{task_id}/runs` | Run a task now |

## Warehouses

| Endpoint | Purpose |
|---|---|
| `GET /warehouses/` | List warehouses |
| `POST /warehouses/` | Register a warehouse |
| `POST /warehouses/check-credentials` | Check warehouse credentials before saving |
| `GET /warehouses/{warehouse_id}` | Get one warehouse |
| `PATCH /warehouses/{warehouse_id}` | Update a warehouse |
| `DELETE /warehouses/{warehouse_id}` | Delete a warehouse |
| `POST /warehouses/{warehouse_id}/check-credentials` | Check edited credentials of a saved warehouse |
| `POST /warehouses/{warehouse_id}/script-runs` | Run a SQL script on the warehouse |
| `GET /warehouses/{warehouse_id}/script-runs/{run_id}` | Get a script run |
| `POST /warehouses/{warehouse_id}/script-runs/{run_id}/cancel` | Cancel a script run |
| `GET /warehouses/{warehouse_id}/tables` | List the warehouse's tables |
| `POST /warehouses/{warehouse_id}/test-connection` | Test the warehouse connection |

## Connector OAuth

| Endpoint | Purpose |
|---|---|
| `POST /connector-oauth/{provider}/exchange` | Exchange an OAuth authorization code |
| `POST /connector-oauth/{provider}/start` | Start an OAuth authorization flow |

## Per-connector-type helpers

| Endpoint | Purpose |
|---|---|
| `POST /bigquery-source/check-credentials` | Check BigQuery credentials |
| `POST /bigquery-source/list-tables` | List BigQuery tables |
| `POST /bigquery-target/check-credentials` | Check target credentials |
| `GET /connector-types/` | List connector types |
| `GET /connector-types/destination-kinds` | List what each target type addresses |
| `POST /db2-dlt-source/check-credentials` | Check Db2 LUW (batch) credentials |
| `POST /db2-dlt-source/list-tables` | List Db2 LUW (batch) source tables |
| `POST /db2-log-source/check-credentials` | Check Db2 LUW credentials and log reader prerequisites |
| `POST /db2-log-source/fetch-schema` | Fetch Db2 LUW table schema for the log reader |
| `POST /db2-log-source/list-tables` | List Db2 LUW tables for the log reader |
| `POST /db2-source/check-credentials` | Check Db2 LUW credentials and ASN prerequisites |
| `POST /db2-source/fetch-schema` | Fetch Db2 LUW table schema |
| `POST /db2-source/list-tables` | List Db2 LUW tables |
| `POST /dlt-source/list-tables` | List DLT source tables |
| `POST /elasticsearch-target/check-credentials` | Check target credentials |
| `POST /facebook-ads-source/list-tables` | List Facebook Ads source tables |
| `POST /filesystem-dlt-source/check-credentials` | Check filesystem source credentials / bucket reachability |
| `POST /filesystem-dlt-source/list-tables` | List configured filesystem source resources |
| `POST /google-ads-source/list-tables` | List Google Ads source tables |
| `POST /hubspot-source/check-credentials` | Check HubSpot credentials |
| `POST /hubspot-source/list-tables` | List HubSpot source tables |
| `GET /hubspot-target/{connector_id}/properties` | List HubSpot properties |
| `POST /hubspot-target/{connector_id}/properties` | Create a HubSpot property |
| `GET /hubspot-target/{connector_id}/property-groups` | List HubSpot property groups |
| `POST /ibmi-dlt-source/check-credentials` | Check IBM i (batch) credentials |
| `POST /ibmi-dlt-source/list-tables` | List IBM i (batch) source tables |
| `POST /ibmi-source/check-credentials` | Check IBM i credentials |
| `POST /ibmi-source/fetch-schema` | Fetch table schema |
| `POST /ibmi-source/list-tables` | List IBM i tables |
| `POST /ibmi-source/selection-plan` | Plan an IBM i table selection |
| `POST /iceberg-target/check-credentials` | Check target credentials |
| `POST /kafka-source/check-credentials` | Check source credentials |
| `POST /kafka-source/fetch-messages` | Sample messages from a Kafka topic |
| `POST /kafka-source/list-topics` | List Kafka topics |
| `POST /mariadb-source/check-credentials` | Check MariaDB credentials |
| `POST /mariadb-source/fetch-schema` | Fetch MariaDB table schema |
| `POST /mariadb-source/list-tables` | List MariaDB tables |
| `POST /mongo-source/check-credentials` | Check MongoDB source credentials |
| `POST /mongo-source/fetch-schema` | Sample a MongoDB collection to find the columns it delivers |
| `POST /mongo-source/list-collections` | List MongoDB collections |
| `POST /mssql-ct-source/check-credentials` | Check SQL Server Change Tracking source credentials |
| `POST /mssql-ct-source/fetch-schema` | Fetch SQL Server table schema |
| `POST /mssql-ct-source/list-tables` | List SQL Server tables for Change Tracking capture |
| `POST /mssql-dlt-source/check-credentials` | Check SQL Server (batch) credentials |
| `POST /mssql-dlt-source/list-tables` | List SQL Server (batch) source tables |
| `POST /mssql-log-source/check-credentials` | Check SQL Server transaction-log source credentials |
| `POST /mssql-log-source/fetch-schema` | Fetch SQL Server table schema |
| `POST /mssql-log-source/list-tables` | List SQL Server tables readable from the transaction log |
| `POST /mssql-source/check-credentials` | Check Microsoft SQL Server credentials |
| `POST /mssql-source/fetch-schema` | Fetch SQL Server table schema |
| `POST /mssql-source/list-tables` | List SQL Server tables |
| `POST /mssql-target/check-credentials` | Check target credentials |
| `POST /mysql-dlt-source/check-credentials` | Check MySQL (batch) credentials |
| `POST /mysql-dlt-source/list-tables` | List MySQL (batch) source tables |
| `POST /mysql-source/check-credentials` | Check MySQL credentials |
| `POST /mysql-source/fetch-schema` | Fetch MySQL table schema |
| `POST /mysql-source/list-tables` | List MySQL tables |
| `POST /oracle-dlt-source/check-credentials` | Check Oracle (batch) credentials |
| `POST /oracle-dlt-source/list-tables` | List Oracle (batch) source tables |
| `POST /oracle-source/check-credentials` | Check Oracle credentials |
| `POST /oracle-source/fetch-schema` | Fetch table schema |
| `POST /oracle-source/list-tables` | List Oracle tables |
| `POST /oracle-target/check-credentials` | Check target credentials |
| `POST /parquet-target/check-credentials` | Check target credentials |
| `POST /pipedrive-source/check-credentials` | Check Pipedrive credentials |
| `POST /pipedrive-source/list-tables` | List Pipedrive source tables |
| `POST /postgres-dlt-source/check-credentials` | Check PostgreSQL (batch) credentials |
| `POST /postgres-dlt-source/list-tables` | List PostgreSQL (batch) source tables |
| `POST /postgres-source/check-credentials` | Check PostgreSQL credentials |
| `POST /postgres-source/fetch-schema` | Fetch table schema |
| `POST /postgres-source/list-tables` | List PostgreSQL tables |
| `POST /postgres-target/check-credentials` | Check target credentials |
| `POST /salesforce-source/check-credentials` | Check Salesforce credentials |
| `POST /salesforce-source/list-tables` | List Salesforce SObjects |
| `POST /sharepoint-source/list-tables` | List SharePoint source tables |
| `POST /shopify-source/list-tables` | List Shopify source tables |
| `POST /snowflake-source/check-credentials` | Check Snowflake credentials |
| `POST /snowflake-source/list-tables` | List Snowflake tables |
| `POST /snowflake-target/check-credentials` | Check target credentials |
| `POST /snowflake-target/warehouses` | List Snowflake warehouses |
| `GET /snowflake-target/{connector_id}/schemas` | List the schemas a dynamic table can be built in |
| `POST /unity-catalog-target/check-credentials` | Check target credentials |
| `POST /unity-catalog-target/warehouses` | List the SQL warehouses a Unity Catalog target can be pointed at |
| `POST /webhook-target/check-credentials` | Check target credentials |
| `POST /zendesk-source/check-credentials` | Check Zendesk credentials |
| `POST /zendesk-source/list-tables` | List Zendesk source tables |

## Schema registry

| Endpoint | Purpose |
|---|---|
| `POST /schemas/{subject}` | Register a schema under a subject in the schema registry |

## Brokers

| Endpoint | Purpose |
|---|---|
| `POST /brokers/` | Check a broker configuration — connectivity and credentials. Creates nothing. |

## Notifications

| Endpoint | Purpose |
|---|---|
| `GET /notifications/count` | Get the current user's unread notification count |

## Audit log

| Endpoint | Purpose |
|---|---|
| `GET /user-logs` | List audit log entries |

## Health checks

| Endpoint | Purpose |
|---|---|
| `GET /healthchecks` | API liveness |
| `GET /healthchecks/broker` | Broker reachability |
| `GET /healthchecks/control-plane` | Control-plane reachability |
| `GET /healthchecks/db` | Database reachability |
| `GET /healthchecks/k8s` | Kubernetes API reachability |
| `GET /healthchecks/schema-registry` | Schema-registry reachability |

## Liveness probes

| Endpoint | Purpose |
|---|---|
| `GET /livez` | Liveness probe |
| `GET /readyz` | Readiness probe |

## SMT jobs

| Endpoint | Purpose |
|---|---|
| `POST /smt/process_mapper` | Preview a single-message-transform mapper against sample records |
