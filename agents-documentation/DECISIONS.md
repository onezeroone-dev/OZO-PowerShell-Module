# Decisions

Append-only. Newest at the bottom. To change a decision, add a new entry that
supersedes the old one, and note that in the old entry.

## D1: Work on branch `development` for onboarding (2026-12-04)

- **Decision:** onboarding work (agent documentation, then review, docs and
  tests) happens on the `development` branch.
- **Alternatives:** a dedicated agent branch per milestone.
- **Why:** decided by the human, 2026-12-04; the consultant checked the
  branch out before onboarding started.
- **Revisit if:** a milestone grows large enough to want its own branch.

## D2: Get-OZOUserInteractive returns False under -NonInteractive (1.8.1, 2026-12-05; approved by the human 2026-12-07)

- **Decision (approved by the human 2026-12-07: change the default, treated as a bug fix because the docs already promised False):** besides `[Environment]::UserInteractive`, check the host's own parameters (`GetCommandLineArgs()`, stopping at `-File`, `-Command`, `-EncodedCommand`, `-CommandWithArgs` or a script path) for `-NonInteractive` or an abbreviation of at least `-noni` (corrected 2026-12-07: pwsh rejects `-non` as ambiguous). On branch `fix-get-ozouserinteractive-noninteractive`, version 1.8.1.
- **Alternatives:** an opt-in switch that keeps the old default, which is what the project handoff rule asks for.
- **Why:** The human asked for the fix to be made directly, rather than as an issue. The documentation already promised False for a non-user-interactive session, and in a `-NonInteractive` session prompts crash anyway. The compatibility risk: a script that uses the function as a gate and is launched with `-NonInteractive` will now stop, where before it carried on. The consultant judged that correct, but it's the human's call before merging.
- **Revisit if:** the human prefers the opt-in form.

## D3: Version 1.9.0, with the review fixes and opt-in features (2026-12-07)

- **Decision (the human):** fix everything in [REVIEW-2026-12-07.md](REVIEW-2026-12-07.md) M1 to M3 and S1 to S8, plus `[OutputType()]` on every function, and add opt-in features: `Send-OZOMail -Port`, `-UseSsl`, `-Credential` (and `-BodyAsHtml`), and `New-OZOSecurePassword -RequireEachClass` and `-AsSecureString`. Release as **1.9.0**, which includes the D2 fix (so there is no separate 1.8.1). Retire `Tests/ozo-tests.ps1`: the Pester suite covers it.
- **Not done:** `[CmdletBinding()]` on the four bare functions (breaks OZO-Publish-PowerShell's `Test-OZOLocalAdministrator -eq $true` calls).
- **Why:** one signing round for all of it; every change is backwards compatible or opt-in. PaulBlart reviews the credential and TLS handling before publishing.

## D4: Send-OZOMail refuses credentials when certificate checking is overridden; live TLS test before release (2026-12-07)

- **Decision (the human, from PaulBlart's M1 in [SECURITY-REVIEW-2026-12-07.md](SECURITY-REVIEW-2026-12-07.md)):** when `-UseSsl` is used and `[System.Net.ServicePointManager]::ServerCertificateValidationCallback` is set, `Send-OZOMail` refuses to send with `-Credential` unless the caller adds a new explicit switch (such as `-AllowCustomCertificateValidation`); without `-Credential` it warns and sends. Don't null the callback (process-wide).
- **Also decided:** 1.9.0 waits for a live test of the TLS path (STARTTLS stripped, untrusted certificate, trusted certificate) against a real Postfix (PaulBlart's L2).
- **Why:** a session-wide "accept any certificate" override, common in admin scripts, would otherwise expose SMTP credentials to an on-path attacker; unit fakes can't prove the real SmtpClient fails closed.

## D5: Run the live TLS tests from the OZO AD Lab client, with a throwaway lab CA (2026-12-08)

- **Decision (the human):** the live STARTTLS tests run from the rebuilt OZO AD Lab Windows 11 client, not the human's workstation. Linny's throwaway lab CA root is imported into that client's `LocalMachine\Root`. The tester reads the relay log with a separate, restricted SSH key, never the agents' root key.
- **Alternatives:** the workstation (trust-store change on the human's own machine); a Microsoft AD CS on the DC (more realistic, but much more setup than this test needs; worth it later for LDAPS or auto-enrolment).
- **Why:** keeps trust-store changes in a disposable VM, tests from a real domain member, and shares the Pester and PowerShell 7 setup with OZOAD's integration run. The human prefers simple.

## D6: Reject a null Send-OZOMail credential in the body (2026-12-08)

- **Decision:** `-Credential` is a plain `[PSCredential]`; the function rejects `$null` as its first statement with a `ParameterBindingException` (error ID `ParameterArgumentValidationError,Send-OZOMail`, category InvalidData), instead of `[ValidateNotNull()]`.
- **Alternatives:** keep `[ValidateNotNull()]` (prompts for a credential on `$null`; hangs under PowerShell Direct on 5.1).
- **Why:** Contesta found the hang on the AD lab client; Pshelly showed the prompt happens in both editions. The visible error stays the same; only the exact exception type (now the base `ParameterBindingException`) and its empty `.ParameterName` differ, and `-Credential` is new in 1.9.0. Consultant's call under the human's "use good judgement" (2026-12-08).
- **Revisit if:** a caller needs `.ParameterName` on the error.

## D7: Lawra's final-check wording (2026-12-08)

- **Decision:** the README trademark line names Active Directory and Visual Studio Code; "VS Code" became "Visual Studio Code"; the `New-OZOSecurePassword` help and docs say `-RequireEachClass` meets the *character requirement* of the AD complexity rule (three of five categories) and that the rule also rejects account or full names and minimum length is separate; SECURITY.md says fixes, like the module, come with no warranty.
- **Why:** Lawra's final check (no blockers): the old AD sentence overclaimed. The Copilot credit for 1.8.0 is left unchanged until the human confirms it (open question).

## D8: Relaunch keeps Bypass; quoted values use the colon form (2026-12-15)

- **Decision:** `Invoke-OZO64BitRelaunch` passes `-ExecutionPolicy Bypass` by default, as the scripts do today, with opt-in `-InheritExecutionPolicy`; Support-Doctor keeps the default. String values are passed as `-Name:"value"` (an empty value as `-Name ""`), because `-File` reads a dash-led separate value as a parameter name. `Test-OZOMicrosoftSignature` takes `-CommonName` (default `Microsoft Corporation`) because Windows and signtool use other CNs; CN and O are read from the certificate's encoded names.
- **Alternatives:** pass the parent's policy always (changes callers' behaviour); BL's `-Name "value"` form (fails for dash-led values).
- **Why:** backwards compatibility for the scripts; PaulBlart's L2 and batch B L3; Pshelly's tests.
- **Revisit if:** a caller runs under an AllSigned policy that must hold in the child.

## D9: A time-out stops the program's whole job object; breakaway is refused (2026-12-21)

- **Decision (the human chose the job object, 2026-12-21; the human accepted Pshelly's breakaway choice the same day):** `Invoke-OZOCapturedProcess` puts the program in an unnamed Windows job object with no limits, created by `New-OZOProcessJob`, and a time-out or Ctrl+C runs `taskkill /T`, then `TerminateJobObject`, then `Kill`. A program that asks to break away from the job gets an error. If the job can't be made or assigned, it falls back to `taskkill` alone, with a verbose message.
- **Alternatives:** narrow the docs to "programs whose parent is still running" (Contesta's other option); allow breakaway (a program could escape the time limit); kill on job close (would stop programs a normal run leaves running, which is documented behaviour); `Add-Type` for the P/Invoke (runs csc.exe through TEMP, 330 to 450 ms).
- **Why:** `taskkill /T` misses a program whose parent has ended (B2). The type is built in memory with Reflection.Emit (25 to 90 ms, once per import). PaulBlart: no security problem; the job isn't a security boundary, and the docs say so.
- **Revisit if:** a real caller's program needs to break away, or an endpoint product blocks the Reflection.Emit type.

## D10: On 5.1, swap the private input encoding field around Process.Start (2026-12-21)

- **Decision:** to stop .NET Framework writing a byte order mark into the program's standard input (B1), swap `[System.Console]._inputEncoding` for `UTF8Encoding($false)` around `Process.Start`, restore it in a `Finally`, under `Monitor.TryEnter([System.Console])` with a 10 s limit. If the lock isn't had in time, start without the swap and say so with `-Verbose`. The wait counts against `TimeoutSeconds`.
- **Alternatives:** set `[Console]::InputEncoding` (Contesta's first idea; throws without a console and discards buffered input); `Monitor.Enter` without a limit (PaulBlart L1: can defeat the time limit and Ctrl+C).
- **Why:** leaves no trace on the console. The 10 s limit is far above the milliseconds the lock is normally held and above the 3 s the R-2 test needs.
- **Revisit if:** the private field disappears in a .NET Framework update (the old behaviour returns silently; the G10 tests would fail).
