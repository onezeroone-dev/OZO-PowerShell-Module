# Send-OZOMail

Module: [OZO](../README.md)

Sends an email message through an SMTP server.

## Syntax

### Default (Default)

```Syntax
Send-OZOMail
    [-To] <Array>
    [[-Cc] <Array>]
    [[-Bcc] <Array>]
    [-From] <String>
    [-Subject] <String>
    [-Body] <String>
    [[-Attachments] <Array>]
    [-MailServer] <String>
    [[-Port] <Int32>]
    [[-Credential] <PSCredential>]
    [-UseSsl]
    [-BodyAsHtml]
    [-AllowCustomCertificateValidation]
    [<CommonParameters>]
```

## Description

The `Send-OZOMail` function sends an email message through an SMTP relay server and returns `True` on success.

**By default, the connection is unencrypted and unauthenticated.** The function connects to the server on port 25 without encryption and without signing in, so the message, its addresses and any attachments cross the network in plain text. Use the default only with a relay on a network you trust. Encryption and authentication are opt-in:

- `UseSsl` encrypts the connection with STARTTLS: the connection starts unencrypted and is upgraded before any message or credential is sent. If the server doesn't offer STARTTLS, or its certificate isn't trusted, nothing is sent and the function returns `False`.
- `Credential` signs in to the server. It requires `UseSsl`, so a password is never sent unencrypted.

If the server can't be reached within about 5 seconds, an attachment file is missing, or the server refuses or fails the message, the function writes an error and returns `False`. Invalid addresses and other setup errors are terminating errors.

## Examples

### Example 1: Send a message through an internal relay

```powershell
Send-OZOMail -To "OZO Info <info@onezeroone.dev>" -From "OZO Noreply <noreply@onezeroone.dev>" -Subject "Test" -Body "This is a test." -MailServer "smtp.onezeroone.dev"
```

```Output
True
```

This command sends a plain-text message through an anonymous, unencrypted relay on port 25, and returns `True` when the server accepts it.

### Example 2: Send an HTML message over an encrypted, authenticated connection

```powershell
$Credential = Get-Credential
Send-OZOMail -To "info@onezeroone.dev" -From "noreply@onezeroone.dev" -Subject "Test" -Body "<p>This is a test.</p>" -BodyAsHtml -MailServer "smtp.onezeroone.dev" -Port 587 -UseSsl -Credential $Credential
```

The first command prompts for a user name and password. The second sends an HTML message on port 587, over a connection encrypted with STARTTLS, and signs in with that credential.

### Example 3: Send a report to several recipients with an attachment

```powershell
$Sent = Send-OZOMail -To "ops@onezeroone.dev","it@onezeroone.dev" -Cc "manager@onezeroone.dev" -From "noreply@onezeroone.dev" -Subject "Nightly report" -Body "The report is attached." -Attachments "C:\Reports\nightly.csv" -MailServer "smtp.onezeroone.dev" -Port 587 -UseSsl
If (-not $Sent) { Write-Warning "The report was not sent." }
```

This command sends a message with an attachment to two recipients, with a copy to a third, over a connection encrypted with STARTTLS, and warns if sending fails.

## Parameters

### -AllowCustomCertificateValidation

Allows `Credential` with `UseSsl` even when the session has replaced certificate checking with `[System.Net.ServicePointManager]::ServerCertificateValidationCallback`. Without this switch, the function refuses to send a credential in that case and throws a `System.InvalidOperationException` before it connects to anything: a callback such as `{ $true }` accepts any certificate, so an attacker on the network could read the password. Use it only when you know what the callback checks.

#### Parameter properties

| | |
|---|---|
| Type: | SwitchParameter |
| Default value: | False |
| Supports wildcards: | False |
| DontShow: | False |

#### Parameter sets

(All)

| | |
|---|---|
| Position: | Named |
| Mandatory: | False |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -Attachments

Specifies the paths of files to attach. If a file is missing, the function sends nothing, writes an error and returns `False`.

#### Parameter properties

| | |
|---|---|
| Type: | Array |
| Default value: | None |
| Supports wildcards: | False |
| DontShow: | False |

#### Parameter sets

(All)

| | |
|---|---|
| Position: | 6 |
| Mandatory: | False |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -Bcc

Specifies hidden recipients, in the same forms as `To`. Other recipients don't see these addresses.

#### Parameter properties

| | |
|---|---|
| Type: | Array |
| Default value: | None |
| Supports wildcards: | False |
| DontShow: | False |

#### Parameter sets

(All)

| | |
|---|---|
| Position: | 2 |
| Mandatory: | False |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -Body

Specifies the body of the message, as plain text unless you use `BodyAsHtml`.

#### Parameter properties

| | |
|---|---|
| Type: | String |
| Default value: | None |
| Supports wildcards: | False |
| DontShow: | False |

#### Parameter sets

(All)

| | |
|---|---|
| Position: | 5 |
| Mandatory: | True |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -BodyAsHtml

Indicates that the body is HTML rather than plain text.

#### Parameter properties

| | |
|---|---|
| Type: | SwitchParameter |
| Default value: | False |
| Supports wildcards: | False |
| DontShow: | False |

#### Parameter sets

(All)

| | |
|---|---|
| Position: | Named |
| Mandatory: | False |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -Cc

Specifies additional recipients, in the same forms as `To`.

#### Parameter properties

| | |
|---|---|
| Type: | Array |
| Default value: | None |
| Supports wildcards: | False |
| DontShow: | False |

#### Parameter sets

(All)

| | |
|---|---|
| Position: | 1 |
| Mandatory: | False |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -Credential

Specifies the user name and password for SMTP authentication. Requires `UseSsl`, so the password is never sent unencrypted. Without `UseSsl`, the function throws a `System.ArgumentException` before it connects to anything. The credential is never written to any output stream.

If `Credential` is `$null` or the empty credential `[PSCredential]::Empty`, the function throws a parameter-validation error (error ID `ParameterArgumentValidationError`, category `InvalidData`) before it connects to anything; it never prompts. As with other PowerShell commands, a user name on its own, such as `-Credential "ozo-user"`, makes PowerShell prompt for the password, so a script that runs unattended should pass a `PSCredential` object, such as one from `Get-Credential` or a secret store.

#### Parameter properties

| | |
|---|---|
| Type: | PSCredential |
| Default value: | None |
| Supports wildcards: | False |
| DontShow: | False |

#### Parameter sets

(All)

| | |
|---|---|
| Position: | 9 |
| Mandatory: | False |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -From

Specifies the sender's email address, in the same forms as `To`.

#### Parameter properties

| | |
|---|---|
| Type: | String |
| Default value: | None |
| Supports wildcards: | False |
| DontShow: | False |

#### Parameter sets

(All)

| | |
|---|---|
| Position: | 3 |
| Mandatory: | True |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -MailServer

Specifies the name or IP address of the SMTP server that relays the message.

#### Parameter properties

| | |
|---|---|
| Type: | String |
| Default value: | None |
| Supports wildcards: | False |
| DontShow: | False |

#### Parameter sets

(All)

| | |
|---|---|
| Position: | 7 |
| Mandatory: | True |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -Port

Specifies the SMTP port, from 1 to 65535. The default is 25. With `UseSsl`, use a port that offers STARTTLS, usually 587 or 25, not 465.

#### Parameter properties

| | |
|---|---|
| Type: | Int32 |
| Default value: | 25 |
| Supports wildcards: | False |
| DontShow: | False |

#### Parameter sets

(All)

| | |
|---|---|
| Position: | 8 |
| Mandatory: | False |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -Subject

Specifies the subject of the message.

#### Parameter properties

| | |
|---|---|
| Type: | String |
| Default value: | None |
| Supports wildcards: | False |
| DontShow: | False |

#### Parameter sets

(All)

| | |
|---|---|
| Position: | 4 |
| Mandatory: | True |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -To

Specifies the recipients, as an array of email addresses or a comma-separated string. Each address can be plain, such as `noreply@onezeroone.dev`, or include a display name, such as `One Zero One Noreply <noreply@onezeroone.dev>`.

#### Parameter properties

| | |
|---|---|
| Type: | Array |
| Default value: | None |
| Supports wildcards: | False |
| DontShow: | False |

#### Parameter sets

(All)

| | |
|---|---|
| Position: | 0 |
| Mandatory: | True |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### -UseSsl

Indicates that the connection is encrypted with STARTTLS before anything is sent. If the server doesn't offer STARTTLS or its certificate isn't trusted, nothing is sent and the function returns `False`.

#### Parameter properties

| | |
|---|---|
| Type: | SwitchParameter |
| Default value: | False |
| Supports wildcards: | False |
| DontShow: | False |

#### Parameter sets

(All)

| | |
|---|---|
| Position: | Named |
| Mandatory: | False |
| Value from pipeline: | False |
| Value from pipeline by property name: | False |
| Value from remaining arguments: | False |

### CommonParameters

This function supports the common parameters: -Debug, -ErrorAction, -ErrorVariable, -InformationAction, -InformationVariable, -OutBuffer, -OutVariable, -PipelineVariable, -Verbose, -WarningAction, and -WarningVariable. For more information, see [about_CommonParameters](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_commonparameters).

## Inputs

### None

You can't pipe objects to this function.

## Outputs

### System.Boolean

The function returns `True` if the server accepted the message and otherwise `False`.

## Notes

- The default is an anonymous, unencrypted relay on port 25. Anyone who can watch the network between this computer and the server can read the message, its addresses and its attachments. Use `UseSsl` whenever the server supports STARTTLS.
- Implicit TLS (SMTPS, usually on port 465) isn't supported, because `System.Net.Mail.SmtpClient` can't use it. With `UseSsl` on port 465, the function writes a warning and tries STARTTLS; use port 587 or 25 instead.
- `UseSsl` fails closed: if the server doesn't offer STARTTLS, or its certificate isn't trusted, the function sends nothing, writes an error and returns `False`. It never falls back to an unencrypted connection.
- `System.Net.Mail.SmtpClient` checks the server's certificate with `[System.Net.ServicePointManager]::ServerCertificateValidationCallback` when the session has set one. Some scripts set it to `{ $true }` to accept any certificate, which removes the protection STARTTLS gives. With `UseSsl`, the function then writes a warning; with `Credential` as well, it throws a `System.InvalidOperationException` before connecting, unless you add `AllowCustomCertificateValidation`. It never changes or removes the callback, because the callback belongs to the whole session.
- On port 465 the SMTP timeout is 15 seconds instead of the default 100, so a server that waits for implicit TLS fails quickly.
- The credential is never written to any output stream. With the `Verbose` common parameter, the function says which server and port it uses, whether the connection uses STARTTLS and whether it's authenticated, but never the user name or password.
- Before version 1.9.0, the function always used port 25 without encryption or authentication, and checked the server with `Test-NetConnection`. It now checks the server with a short TCP connection, which keeps the same result: `False` and an error if the server can't be reached.

## Related Links

- [about_CommonParameters](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/about/about_commonparameters)
- [SmtpClient class (Microsoft .NET documentation)](https://learn.microsoft.com/dotnet/api/system.net.mail.smtpclient)
