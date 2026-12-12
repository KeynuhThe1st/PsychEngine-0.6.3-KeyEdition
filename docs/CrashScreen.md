# Crash screen

Desktop builds use an OpenFL crash overlay adapted from the local Codename Engine CrashHandler and its `codenameerrorbg.png` asset. The screen shows the actual error (including Null Object Reference), stack trace, and crash-log path. Scroll long reports with the mouse wheel or Up/Down.

Quit Game exits. Restart Engine launches a fresh executable, then exits the crashed process. Windows uses CreateProcessW, preserving the working directory and supporting Unicode executable paths. Restart failures appear on the screen and allow another attempt. Unsaved editor changes cannot survive a crash/restart.

CrashGame catches initialization and frame failures, blocks further game updates, and suppresses focus callbacks while the overlay is active. Main installs the handler before game setup. Native hxcpp critical errors are rethrown to bypass its Windows dialog. Logs remain in `crash/`; failure to write a log does not prevent the screen.

Manual verification after building:
1. Temporarily throw "Crash screen test" in a state update; confirm the error screen replaces the native popup and audio stops.
2. Resize the window and scroll a long stack; check both buttons stay accessible.
3. Click Restart Engine; confirm a fresh title screen and no leftover crashed process.
4. Trigger again and click Quit Game; confirm the process exits.
5. Repeat with a null object access and a failure during state creation; remove the temporary fault afterward.
