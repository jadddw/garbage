Set WshShell = CreateObject("WScript.Shell")
Set args = WScript.Arguments

' Check if arguments provided
If args.Count = 0 Then
    WScript.Echo "Error: No arguments provided"
    WScript.Quit 1
End If

' Build PowerShell command
psCommand = "powershell.exe -NoProfile -ExecutionPolicy Bypass -File """ & args(0) & """"

' Add remaining arguments
If args.Count > 1 Then
    For i = 1 To args.Count - 1
        psCommand = psCommand & " " & args(i)
    Next
End If

' Run completely hidden (0 = hidden, False = don't wait)
WshShell.Run psCommand, 0, False

Set WshShell = Nothing
