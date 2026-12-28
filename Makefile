FLUTTER := /snap/bin/flutter
DART := /snap/bin/dart
# prices.env (git-ignored) holds PRICES_API_URL, PRICES_API_KEY and GOOGLE_SERVER_CLIENT_ID.
ENVFILE := $(if $(wildcard prices.env),--dart-define-from-file=prices.env)

.PHONY: help get analyze format test run build-debug build-release build-web run-web clean

help:
	@echo "FinBalance Development Commands:"
	@echo "  make get           - Install dependencies"
	@echo "  make analyze       - Run static analysis"
	@echo "  make format        - Format Dart source files"
	@echo "  make test          - Run all automated tests"
	@echo "  make run           - Run the application"
	@echo "  make run-web       - Run application in Chrome"
	@echo "  make build-debug   - Build Android debug APK"
	@echo "  make build-release - Build Android release APK"
	@echo "  make build-web     - Build Flutter Web application"
	@echo "  make clean         - Clean Flutter build artifacts"

get:
	$(FLUTTER) pub get

analyze:
	$(FLUTTER) analyze

format:
	$(DART) format --set-exit-if-changed lib test

test:
	$(FLUTTER) test

run:
	$(FLUTTER) run $(ENVFILE)

build-debug:
	$(FLUTTER) build apk --debug $(ENVFILE)

build-release:
	$(FLUTTER) build apk --release $(ENVFILE)

build-web:
	$(FLUTTER) build web

run-web:
	$(FLUTTER) run -d chrome

clean:
	$(FLUTTER) clean
