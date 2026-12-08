# Release signing and recovery

CHG-055, 10 November 2026. The owner reported that Play Console requires `com.sungati.sugarfall`. RC7 is signed with the existing release key. The package requirement is user reported, and Console acceptance remains pending.


The key was created on 3 November 2026 after the owner confirmed there was no existing Play app or release key. On 4 November the owner reported that the Play app had been created. The existing key was rechecked successfully; the exact Console page, package registration, account completion and Play App Signing enrollment have not been verified.

| Field | Value |
| --- | --- |
| Current Android application ID | `com.sungati.sugarfall` |
| Historical RC1–RC6 application ID | `com.qriscuit.sugarfall` |
| Initial candidate | `0.8.0-rc1`, version code `30` |
| Latest local candidate | [`0.8.0-rc8`, version code `49`](ANDROID_SUGARFALL_v0.8.0-rc8.md) |
| Key alias | `sugarfall-release` |
| Keystore | PKCS12, RSA 4096, SHA256withRSA |
| Certificate SHA-256 | `e31ab7654afed05f9acd5fb6b59846d990198b8005d8fafd01e070c1dbc4dc29` |
| Certificate validity | 3 November 2026 through 21 March 2054 |

The original workstation record places the keystore at `private/release-signing/sugarfall-release.keystore` at the workspace root, outside the Godot project and excluded from Git. Its password was stored as Windows DPAPI-encrypted `signing-credentials.xml` in the same protected directory. The keystore and credentials are absent from the current clone. A public certificate does not contain the private key. No password is committed to export presets or printed by the authoring tools.

`tools/Import-ReleaseSigningEnvironment.ps1` must run under the Windows account that created the encrypted credential record. Dot-source it only in a trusted build process. It sets Godot's three release-keystore environment variables; clear them in a `finally` block after signing. A sandbox account cannot decrypt the owner's record. Godot documents these environment overrides in [Android export settings](https://docs.godotengine.org/en/4.6/tutorials/export/exporting_for_android.html#environment-variables).

The build workflow exports unsigned Android artifacts, then signs using `apksigner`/`jarsigner` with environment-variable password references. This keeps the password out of command arguments and Gradle logs. Do not add passwords to `export_presets.cfg`, shell history or GitHub workflows.

## Required owner backup

The GitHub source backup deliberately does **not** back up the private key. Keep an encrypted offline copy of the keystore and store the actual password in a password manager or another secure recovery store. The DPAPI XML is tied to this Windows account/machine and is **not a portable password backup**. Restore and verify both key and password before retiring this computer. The owner's off-device signing backup has not yet been confirmed.

`tools/New-ReleaseSigningKey.ps1` refuses to overwrite an existing key or credential file. Do not replace the existing identity in place. A separately generated upload key may be prepared for an authorized Play upload-key reset as described below. Record the Play-managed app-signing certificate and upload-key role separately.

## Upload-key reset preparation and Pixel testing

5 December 2026. The original keystore is on a PC under repair. A replacement **upload** key was generated under the Windows workspace owner's account and stored separately with an explicit access list and a DPAPI-protected password record. The public PEM is `PLINKO/builds/android-release/upload-key-reset-20261205/sugarfall-upload-certificate.pem` on the build workstation. Its certificate SHA-256 is `6fb0a40bdbc2542957424b883f0aaf0958dac8fbff06bca60102b579c2e4f8f3`. The owner uploaded the PEM and submitted the reset. Play Console shows it is processing and that the replacement will become valid **7 December 2026 at 7:27 p.m.**, as displayed in Console. The [locally signed RC10 candidate](ANDROID_SUGARFALL_v0.8.0-rc10.md) passed verification against the new fingerprint. The default upload identity stays pinned to the original until Play confirms activation and shows the expected replacement fingerprint.

6 December 2026. Play's **Upload key** section showed the matching replacement fingerprint and the pending reset notice. Play rejected the signed billing QA AAB, code 54, during Internal testing upload validation with an earliest upload time of **8 December 2026 at 00:27:45 UTC**, which is **7 December at 7:27:45 p.m. ET**. **All app bundles** still showed only RC7/code 48 afterward. [Publication walkthrough](GOOGLE_PLAY_PIPELINE.md#4-upload-the-aab-and-release-to-the-intended-test-track).

7 December 2026. After activation, the registered upload fingerprint matched the staged code 54 signing certificate. Play accepted the signed QA AAB with SHA-256 `1582ca0baae921cb92dcb40e17954f73b3e9019aebbfdb848be5da3716804859` and published it to Internal testing. The source verification defaults still identify the original upload certificate. Updating those defaults and confirming a portable backup remain separate signing tasks. [Upload and rollout evidence](GOOGLE_PLAY_PIPELINE.md#4-upload-the-aab-and-release-to-the-intended-test-track).

1. Continue the original-PC repair and look for the original release keystore and its actual password. If recovered, verify its public certificate against the existing record and Play Console's upload certificate before using it. Store a verified encrypted off-device keystore backup and a portable password-manager entry; the machine-bound DPAPI file alone is not a portable password backup.
2. Keep any prepared replacement key in a separate protected location, clearly labelled as a **new upload key**. Do not overwrite the old keystore, credentials, certificate record or preview key. Secure and independently back up the new private keystore and its actual password; keep both out of Git and ordinary project records.
3. Confirm the app's Play App Signing and upload-certificate state in Console. If a reset is later authorized and needed, the account owner requests it using only the replacement key's **public PEM certificate**. Never upload or share the private keystore or password. Google states that an upload-key reset does not change the Play-managed app-signing key used for distributed APKs. [Google's reset procedure](https://support.google.com/googleplay/android-developer/answer/9842756).
4. Once Console confirms the replacement upload certificate is registered and its fingerprint matches the prepared key, update any intentionally pinned upload-certificate verifier or build configuration in a reviewed change. Verify the exact newly signed artifact and record the new and old fingerprints by role. Do not alter the Play-managed app-signing fingerprint or assume registration from PEM creation or submission alone.

The separate preview signer is unaffected by a Play upload-key reset. The available local debug key does not match the existing preview certificate; the staged [0.7.22 preview](ANDROID_SUGARFALL_v0.7.22.md) is unsigned and has not replaced the Drive APK. The Drive preview remains 0.7.21. The Pixel passed a startup, Settings and background/resume smoke on its installed 0.7.19 preview. Play installation, install-over save retention and the full [device acceptance protocol](AREA_PLAYTEST.md) remain open. Do not uninstall the only existing preview or erase its data to work around a signature mismatch.

## Preview compatibility

The release package installs separately from `org.pegfoundry.prototype.preview`. It does not overwrite the preview or automatically import its progress. Simulated preview purchases are not real paid entitlements. Public candidates disable simulated commerce and developer controls while retaining ordinary game progression.

## Checked build commands

From the repository root, run `PLINKO/tools/Setup-AndroidRelease.ps1 -Preflight`, then `PLINKO/tools/Build-AndroidRelease.ps1` with a new output directory. The build prepares its cache automatically if needed; `Setup-AndroidRelease.ps1` can also prepare or check it separately. Setup reads no signing credential. Build exports unsigned artifacts before importing the existing key, verifies the public certificate fingerprint before signing, and clears the credential environment afterward. The public DER/PEM certificate and `certificate-sha256.txt` are exported beside the build; the private key is not copied. See [the complete command sequence](ANDROID_RELEASE_BUILD.md).

## Which SHA-256 belongs in Console

The fingerprint in the table identifies the **signing certificate**. It is different from the SHA-256 of an APK or AAB file, which changes with each build. This existing key signs the candidate submitted to Play; the distribution certificate may differ after Play App Signing is configured. [Android signing guide](https://developer.android.com/studio/publish/app-signing).

For a new package-name registration, Console may request this certificate fingerprint. An existing-package ownership challenge can instead require an account-specific `adi-registration.properties` file in a signed APK. No challenge snippet or completed registration is recorded; the ordinary candidate APK does not establish that such a challenge has been met. [Package registration guide](https://support.google.com/googleplay/android-developer/answer/16761053?hl=en).
