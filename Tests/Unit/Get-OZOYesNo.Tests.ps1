BeforeAll {
    # Load the module under test
    . (Join-Path -Path $PSScriptRoot -ChildPath "..\Support\Import-OZOUnderTest.ps1")
    # The queued answers that the Read-Host mock returns, and a guard that stops a runaway loop
    $script:Answers = [System.Collections.Generic.Queue[Object]]::new()
    $script:RunawayLimit = 20
}

Describe "Get-OZOYesNo" {
    BeforeEach {
        $script:Answers.Clear()
        $script:ReadCount = 0
        # Replace Read-Host inside the module; it returns the queued answers and throws when they run out, so no test can prompt or hang
        Mock -CommandName Read-Host -ModuleName OZO -MockWith {
            $script:ReadCount++
            # Determine if the function has read more often than any test allows
            If ($script:ReadCount -gt $script:RunawayLimit) { throw "Runaway: Read-Host was called more than $($script:RunawayLimit) times." }
            # Determine if the queued answers have run out
            If ($script:Answers.Count -eq 0) { throw "Runaway: the test supplied no more answers." }
            $script:Answers.Dequeue()
        }
    }
    It "returns '<Expected>' for the answer '<Answer>'" -ForEach @(
        @{ Answer = "y"; Expected = "y" }
        @{ Answer = "Y"; Expected = "y" }
        @{ Answer = "yes"; Expected = "y" }
        @{ Answer = "YES"; Expected = "y" }
        @{ Answer = "  y  "; Expected = "y" }
        @{ Answer = "n"; Expected = "n" }
        @{ Answer = "N"; Expected = "n" }
        @{ Answer = "No"; Expected = "n" }
        @{ Answer = "yellow"; Expected = "y" }
        @{ Answer = "nope"; Expected = "n" }
    ) {
        $script:Answers.Enqueue($Answer)
        $Result = @(Get-OZOYesNo)
        $Result.Count | Should -Be 1
        $Result[0] | Should -BeOfType [String]
        $Result[0] | Should -BeExactly $Expected
        Should -Invoke -CommandName Read-Host -ModuleName OZO -Times 1 -Exactly
    }
    It "prompts with (Y/N)" {
        $script:Answers.Enqueue("y")
        $null = Get-OZOYesNo
        Should -Invoke -CommandName Read-Host -ModuleName OZO -Times 1 -Exactly -ParameterFilter { $Prompt -eq "(Y/N)" }
    }
    It "treats an empty line as an answer to ignore, not as the end of input" {
        ForEach ($Answer in @("", "n")) { $script:Answers.Enqueue($Answer) }
        Get-OZOYesNo | Should -BeExactly "n"
        Should -Invoke -CommandName Read-Host -ModuleName OZO -Times 2 -Exactly
    }
    It "ignores stray arguments, as a function without CmdletBinding does" {
        $script:Answers.Enqueue("y")
        { Get-OZOYesNo -eq "y" } | Should -Not -Throw
    }
    It "asks again after empty, whitespace or unrecognised answers" {
        ForEach ($Answer in @("", "   ", "maybe", "1", "x", "Y")) { $script:Answers.Enqueue($Answer) }
        Get-OZOYesNo | Should -BeExactly "y"
        Should -Invoke -CommandName Read-Host -ModuleName OZO -Times 6 -Exactly
    }
    It "lets a Read-Host failure, such as NonInteractive mode, through as a terminating error" {
        Mock -CommandName Read-Host -ModuleName OZO -MockWith { throw [System.Management.Automation.PSInvalidOperationException]::new("PowerShell is in NonInteractive mode. Read and Prompt functionality is not available.") }
        { Get-OZOYesNo } | Should -Throw -ExceptionType ([System.Management.Automation.PSInvalidOperationException])
        Should -Invoke -CommandName Read-Host -ModuleName OZO -Times 1 -Exactly
    }
    It "stops at the end of redirected input, where Read-Host returns null, instead of looping forever" -Tag "M2" {
        # Read-Host returns $null at the end of redirected standard input (verified on 5.1 and 7); an empty line is "" instead
        Mock -CommandName Read-Host -ModuleName OZO -MockWith {
            $script:ReadCount++
            # Determine if the function has read more often than any test allows
            If ($script:ReadCount -gt $script:RunawayLimit) { throw "Runaway: Read-Host was called more than $($script:RunawayLimit) times." }
            $null
        }
        $Thrown = $null
        Try { $null = Get-OZOYesNo } Catch { $Thrown = $_ }
        $Thrown | Should -Not -BeNullOrEmpty
        $Thrown.Exception.Message | Should -Not -Match "Runaway"
        $Thrown.Exception | Should -BeOfType [System.IO.EndOfStreamException]
        Should -Invoke -CommandName Read-Host -ModuleName OZO -Times 1 -Exactly
    }
}
