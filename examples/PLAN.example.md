# JWT authentication

> Example of a Large-tier plan written by the `spec` skill. Your plans will follow this shape.

## Goal
Protected API routes accept a valid JWT in the `Authorization` header and reject everything else with 401.

## Non-goals
- Refresh tokens
- OAuth or social login
- Password reset

## Approach
Store users with bcrypt-hashed passwords. `POST /login` checks the credentials and returns a signed JWT that expires after 1 hour. A `require_auth` decorator validates the token on protected routes. The signing secret comes from the `JWT_SECRET` environment variable, and the app refuses to start without it.

## Tasks

### T1: User model
- Files: app/models/user.py, tests/test_user_model.py
- Test: creating a user stores a hashed password, never the plaintext
- Depends on: none

### T2: Password hashing utilities
- Files: app/auth/passwords.py, tests/test_passwords.py
- Test: `verify(hash(p), p)` is true, and `verify(hash(p), "wrong")` is false
- Depends on: none

### T3: Login endpoint
- Files: app/routes/auth.py, tests/test_login.py
- Test: correct credentials return 200 with a token. Wrong password returns 401 with the same message as an unknown user.
- Depends on: T1, T2

### T4: Route guard
- Files: app/auth/guard.py, app/routes/protected.py, tests/test_guard.py
- Test: requests with no token, a malformed token, or an expired token get 401. A valid token gets 200.
- Depends on: T3

## Risks
- **Missing secret in production:** fail fast at startup if `JWT_SECRET` is unset.
- **User enumeration through error messages:** use one generic "invalid credentials" response for every login failure.
- **Clock skew on expiry:** allow 30 seconds of leeway when checking expiry.

## Waves
- Wave 1: T1, T2 (parallel)
- Wave 2: T3
- Wave 3: T4
