.PHONY: ci ci-full format analyze test e2e integration-test fix-loop upload-symbols setup-automation release-mobile

ci: format analyze test integration-test

ci-full:
	./scripts/run-full-tests.sh

format:
	dart format --set-exit-if-changed .

analyze:
	flutter analyze --no-fatal-infos --no-fatal-warnings

test:
	flutter test

e2e:
	cd e2e && npm ci && npx playwright test

integration-test:
	flutter test test/integration/

upload-symbols:
	./scripts/upload-sentry-symbols.sh

fix-loop:
	./scripts/test-fix-loop.sh

setup-automation:
	node scripts/setup-automation.mjs

release-mobile:
	@echo "Trigger mobile store release via GitHub Actions:"
	@echo ""
	@echo "  gh workflow run mobile-release.yml \\"
	@echo "    -f platform=both \\"
	@echo "    -f track=internal \\"
	@echo "    -f version_name=1.0.3 \\"
	@echo "    -f build_number=2"
	@echo ""
	@echo "See docs/RELEASE.md for secrets setup and track options."
