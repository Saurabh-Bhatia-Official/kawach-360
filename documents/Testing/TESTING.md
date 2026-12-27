# Testing Strategy

- **Backend Unit & Integration Tests (`backend/src/test/`):** Phone validation unit tests + full Spring Boot `MockMvc` CRUD, search, single-call initiation, dashboard aggregation, validation rejection, and call-history preservation test against H2 in-memory DB.
- **Frontend Unit & Widget Tests (`frontend/test/`):** Phone validator tests, `CallingService` URI formatting tests, navigation smoke tests, contact addition + Call button rendering, and optional passcode gate tests.
- **End-to-End Localhost Smoke Test (`tests/integration/smoke_test.ps1`):** Verifies the live backend API on `http://localhost:8080/api/v1` and cleans up its temporary test record.
