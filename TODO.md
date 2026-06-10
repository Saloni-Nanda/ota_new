- [ ] Implement redirect-after-login:
  - [ ] Add redirectRoute (and optional redirectArgs) to AuthController
  - [ ] Update ensureLoggedIn to accept/store target route + args
  - [ ] Update LoginPage: on successful login, navigate back to stored route (or main default)
  - [ ] Update protected call sites to pass the correct redirect target (route + args)
  - [ ] Run `flutter analyze` and fix any compile issues
  - [ ] Smoke-test: protected page → login → returns to protected page

