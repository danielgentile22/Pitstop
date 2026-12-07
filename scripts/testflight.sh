#!/bin/bash
# Ships to TestFlight with the shared ship (~/Projects/skills/scripts/ios/ADOPTION.md):
# clean pushed main, a Mac-wide lock, scripts/check.sh as the gate, archive, export,
# upload, ledger, kept archive, processing wait, What to Test notes and a git tag.
# Settings are in ios.conf; credentials in ~/.appstoreconnect/asc.env and signing.env.
#
#   scripts/testflight.sh              # ship
#   scripts/testflight.sh --dry-run    # check credentials, profiles and plan only
#   scripts/testflight.sh --no-upload  # check, archive and export only
exec "$HOME/Projects/skills/scripts/ios/ship.sh" "$@"
