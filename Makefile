SHELLCHECK := koalaman/shellcheck:v0.12.0@sha256:58f379f5dc85dd049c9795f66706745f7cf9c8638f5149f4a5b87c0d42de4149
HADOLINT := hadolint/hadolint:v2.19.0@sha256:bc75d960fda2b159d4cb351f4c0858bc96b0084ec2620de1dd64a8311f2aa202
LINT := docker run --rm -v "$(CURDIR):/mnt:ro" -w /mnt
# build.sh's swappable components; a --build-arg without a value takes it from
# the environment (or make's command line) and is skipped when that's unset.
COMPONENTS := GOKZ GOKZ_SHA256 STEAMWORKS STEAMWORKS_SHA256 GLOBALAPI GLOBALAPI_SHA256

.PHONY: check lint build bundle clean outdated

check: lint build

lint:
	$(LINT) $(SHELLCHECK) server/*.sh maps/*.sh replays/*.sh tools/*.sh
	$(LINT) --entrypoint /bin/hadolint $(HADOLINT) Dockerfile

# Downloads always rerun, since a cached layer would hide a dead link.
build:
	docker build --no-cache-filter build -t gokz-docker:check $(COMPONENTS:%=--build-arg %) .
	docker build --no-cache-filter maps --target maps -t gokz-docker-maps:check .
	docker build --no-cache-filter replays --target replays -t gokz-docker-replays:check .

bundle:
	docker build --target bundle --output dist $(COMPONENTS:%=--build-arg %) .
	mv dist/files.txt dist/removed.txt bundle/

clean:
	rm -rf dist

outdated:
	@tools/outdated.sh
