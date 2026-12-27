# Backend Tests

Spring Boot unit and MockMvc integration tests live in `backend/src/test/java/com/ecms/`:
- `PhoneNumberUtilsTest.java`: Validates phone number normalization, optional alt numbers, rejection rules, and dialable conversion.
- `ContactAndCallApiIntegrationTest.java`: End-to-end CRUD, search, individual calling URI generation, dashboard summary, invalid input handling, and call history preservation after contact deletion (runs against in-memory H2).

Run from `backend/`:
```bash
mvn test
```
