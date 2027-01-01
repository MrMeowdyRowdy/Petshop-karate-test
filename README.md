# Petshop-karate-test

API tests for the [Swagger Petstore](https://petstore.swagger.io/) written with Karate.

[![API tests](https://github.com/MrMeowdyRowdy/Petshop-karate-test/actions/workflows/api-tests.yml/badge.svg)](https://github.com/MrMeowdyRowdy/Petshop-karate-test/actions/workflows/api-tests.yml)
[Latest report](https://mrmeowdyrowdy.github.io/Petshop-karate-test/)

## What it tests

Six features under `src/test/resources/examples/petstore/`, 22 scenarios (every scenario is `@regression`):

| Feature | Scenarios | Tags | Checks |
|---|---|---|---|
| `pet.feature` | 5 | 4 `@smoke` | create, get, update, find by status, delete then `404` |
| `pet-outline.feature` | 3 (Scenario Outline) | | one pet per status from `petStatuses.json`, found by status, deleted |
| `pet-schema.feature` | 3 (Scenario Outline) | `@smoke` | `match each` with fuzzy matchers (`#number`, `##string`, `##array`) on `findByStatus` |
| `store.feature` | 2 | `@smoke` | place, get, delete order then `404`; inventory is a map of numbers |
| `user.feature` | 1 | `@smoke` | create, login (session message), get, update, delete, then `404` |
| `quirks.feature` | 8 | `@api-quirk`, 3 also `@public-only` | documents what the API really does on bad input (see Findings) |

Totals: 10 `@smoke`, 22 `@regression`, 8 `@api-quirk`. Against the Docker image the 3 `@public-only` scenarios are skipped (19 run).

## Design choices

- **Karate** gives HTTP calls, JSON matching and reports without glue code.
- **Environments** in `src/test/resources/karate-config.js`, picked with `-Dkarate.env`: `local` is the Docker image `swaggerapi/petstore` at `http://localhost:8080/v2`; `public` (default) is `https://petstore.swagger.io/v2`. CI uses `local` on every push because a container you own is deterministic; `public` runs nightly and never fails the build, because a shared server is not under our control.
- **Retries with a cooldown** (`retry` set once in the config: 10 tries, 2 s apart, used with `retry until`), because the public Petstore is eventually consistent: a read right after a write can `404`, and `findByStatus` lags (see Findings). They wrap reads after writes and the `findByStatus` calls that can answer `500`; the assertions that follow still run on the final response.
- **Collision-safe IDs**: the API lets the client choose IDs and the data is shared with the world. Every feature draws a random 31-bit id (`newId()` in the config; wider ids turn into `4.1E11` in URL paths because Karate numbers are doubles), and every Outline row draws its own. Features share nothing, so they can run in parallel.
- **Parallel run**: `PetRunner` uses `Runner.parallel(4)`. Karate also runs scenarios of one feature in parallel, so `pet.feature`, whose scenarios form one lifecycle, is marked `@parallel=false`. (Without it, the "get" scenario once read the already-updated pet and failed.)
- **Quirk tagging**: scenarios that assert surprising-but-real behaviour are tagged `@api-quirk`, so they are visible as a group and a change in the server shows up as one clear failure. Those whose exact response I only observed on the public server are also `@public-only` and are skipped on `local`.
- **Two reports** from `PetRunner`: the Karate summary and Cucumber HTML reports.

Layout:

```
src/test/java/examples/petstore/PetRunner.java    # parallel runner + Cucumber report generation
src/test/resources/karate-config.js               # baseUrl per env, retry, newId()
src/test/resources/examples/petstore/             # *.feature, petData.json, petStatuses.json
.github/workflows/api-tests.yml
```

## Run it

Prerequisites: Java 17 or newer. Maven is not needed; the wrapper downloads it.

```bash
./mvnw clean verify                                    # public server (default)
docker run -d -p 8080:8080 -e SWAGGER_BASE_PATH=/v2 swaggerapi/petstore:1.0.9
./mvnw clean verify -Dkarate.env=local                 # local Docker petstore
./mvnw verify -Dkarate.options="--tags @smoke"         # only the smoke scenarios
./mvnw verify -Dkarate.options="--tags @api-quirk"     # only the documented quirks
```

On Windows use `mvnw.cmd`. Reports:

- Karate summary: `target/karate-reports/karate-summary.html`
- Cucumber HTML reports: `target/cucumber-html-reports/overview-features.html`

## CI

`.github/workflows/api-tests.yml`:

- **test** (every push and pull request to `master`, plus nightly and manual): starts `swaggerapi/petstore:1.0.9`, pinned by digest, as a service container, waits until `/v2/store/inventory` answers, then runs `./mvnw -B verify -Dkarate.env=local`.
- **public** (nightly and manual only): the same suite against `petstore.swagger.io` with `continue-on-error`, so a flaky shared server cannot turn the workflow red.
- **deploy** (`master` only, runs even when tests fail): publishes the reports of the Docker run to GitHub Pages: [mrmeowdyrowdy.github.io/Petshop-karate-test](https://mrmeowdyrowdy.github.io/Petshop-karate-test/) opens the Karate summary, the Cucumber report is under `/cucumber-html-reports/`.

The reports of the public run, and of the Docker run on pull requests, are artifacts (`reports-public`, `reports-local`), kept for 7 days.

## Findings

Observed against the public `petstore.swagger.io/v2` endpoint on 2026-10-20 (the Docker image was not available on the machine where the suite was written; see the last row):

| Observation | Effect on tests | Handling |
|---|---|---|
| A created or updated pet is not always readable right away. | GET `/pet/{id}` returns intermittent `404`; `findByStatus` may not list the updated pet. | Retry with a cooldown before asserting. Mitigated. |
| `findByStatus` sometimes answers `500 something bad happened` on the big shared lists. | A schema check can fail for reasons unrelated to the data. | `retry until responseStatus == 200`. |
| The API does not generate IDs; the client picks one. | A colliding ID makes the insert fail silently. | Random per-feature IDs; cannot be fully excluded because the public data is shared. |
| The API answers `200` even when the insert is useless: `POST /pet` with `{}` creates a nameless pet with a huge generated id. | A green status is not proof that the write is meaningful. | Quirk scenario asserts it and deletes the junk record; real tests read the pet back. |
| Invalid input is not rejected: unknown or missing `status` in `findByStatus` returns `200` and `[]`. | Cannot test validation by status code. | Quirk scenarios assert the `200 []`. |
| A non-numeric id (`/pet/abc`, `/store/order/abc`) gives `404` with a Java `NumberFormatException` in the message, instead of `400`. | Leaks implementation detail. | Quirk scenarios assert `404` and the message. |
| `{"id":"x"}` gives `500 something bad happened`, invalid JSON `400 bad input`. | | `@public-only` quirk scenarios. |
| `DELETE /user/{unknown}` returns `404` with an empty body; `GET /user/login` always succeeds and returns `logged in user session:<number>`. | | Asserted. |
| `/store/inventory` contains arbitrary keys left by other users (`string`, `peric`, ...). | Cannot assert specific keys. | Assert only that it is a map whose values are all numbers, and that `available` exists. |
| The Docker image `swaggerapi/petstore` serves the same v2 API from memory. | Reads are immediately consistent there; the 3 `@public-only` quirk scenarios are not asserted on it because their exact responses were not verified. | Run on every push; green in CI. |
