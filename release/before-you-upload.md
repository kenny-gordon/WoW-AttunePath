# Before you upload

## Only you can do these

1. **Look at the pictures** in `screenshots`. They are cropped from yours. Some player names shine through the window very faintly. For cleaner ones, hide player names in the game settings and take them again.
2. **Create the project** with the texts in `curseforge-page.md`. Choose GPL version 3 as the license. The Questie team allows copying under it, but says it cannot promise that for every past contributor.

## Ten-minute check in the game

Turn on error messages first: `/console scriptErrors 1`. Restart WoW completely.

- [ ] No error when you log in, and the tracker shows
- [ ] `/ap guides`: every guide opens
- [ ] Every tab of every guide opens
- [ ] Clicking a step sets a waypoint in the right place
- [ ] Accept and hand in one quest: the steps tick off by themselves
- [ ] Drag the tracker and window, `/reload`: both stay where you put them
- [ ] Hide the tracker in combat, then fight something
- [ ] Set a key under Key Bindings, AddOns, and try it
- [ ] Turn off all other addons and log in once more
- [ ] The same on a low-level character, and one of the other faction

## Automatic uploads from GitHub

Publishing a GitHub release, a pre-release too, builds the zip, attaches it and sends it to CurseForge. Until you do these steps it only builds and attaches the zip. From then on, every release goes to CurseForge.

1. Create the project on CurseForge. Its number is on the project's page.
2. Make an API token on CurseForge, in your author account under API Tokens.
3. On GitHub: Settings, Secrets and variables, Actions.
   - Tab **Secrets**: a new one called `CF_API_TOKEN`, with the token.
   - Tab **Variables**: a new one called `CF_PROJECT_ID`, with the number.

For each release:

1. In all eight `.toc` files, set the new version, for example `1.0.0-beta3`.
2. In `AttunePath/CHANGELOG.md`, give "Next version" the same name.
3. Commit, push, and publish a release with the tag `v1.0.0-beta3`. The name decides the type: alpha, beta, or a full release without either.

The build stops if a version or the changelog does not match. After an upload it adds the CurseForge file number to the release notes, so running it again does not send the file twice. If an upload fails halfway, look at CurseForge before you run it again.
