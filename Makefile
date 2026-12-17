.PHONY: test app release

test:
	mkdir -p .build
	swiftc -parse-as-library Sources/Plan.swift Sources/Review.swift Tests/Checks.swift -o .build/checks
	.build/checks
	swiftc -target arm64-apple-macos14 -parse-as-library -typecheck Sources/*.swift

app:
	./scripts/package.sh

release: test
	@test -n "$(NOTARY_PROFILE)" && test -n "$(SIGN_ID)"
	./scripts/package.sh
