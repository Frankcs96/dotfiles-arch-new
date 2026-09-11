pragma Singleton

import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd

// Login state, shared by every screen: type on any monitor and the dots show
// on all of them, like hyprlock's field. greetd runs PAM; this answers it.
Singleton {
    id: auth

    // Outside greetd (setup-greeter.sh --preview) nothing is checked: every
    // password fails, Escape quits, and the power actions only log.
    readonly property bool preview: !Greetd.available

    property string buffer: ""
    property string prompt: "password"  // field placeholder
    property bool echo: false           // PAM asked for visible input
    property string failText: ""
    property bool busy: false           // greetd / PAM is working
    property bool leaving: false        // fading out, session about to start

    // Set on Enter: PAM's first question is answered with what was typed.
    property bool answerPending: false

    function append(text: string): void {
        if (busy || leaving) return;
        failText = "";
        buffer += text;
    }

    function backspace(): void { if (!busy) buffer = buffer.slice(0, -1); }
    function clear(): void     { if (!busy) buffer = ""; }

    function submit(): void {
        if (busy || leaving) return;
        const answering = Greetd.state === GreetdState.Authenticating;
        if (buffer.length === 0 && !answering) return; // ignore_empty_input
        failText = "";
        busy = true;
        if (preview) {
            previewFail.restart();
        } else if (answering) {
            // a follow-up question, e.g. a second factor
            Greetd.respond(buffer);
            buffer = "";
        } else {
            answerPending = true;
            Greetd.createSession(Config.user);
        }
    }

    function reset(message: string): void {
        if (!preview && Greetd.state !== GreetdState.Inactive)
            Greetd.cancelSession();
        failText = message;
        buffer = "";
        prompt = "password";
        echo = false;
        busy = false;
        leaving = false;
        answerPending = false;
        failClear.restart();
    }

    function power(action: string): void {
        if (preview) {
            console.log("preview: would run systemctl", action);
            return;
        }
        powerProc.command = ["systemctl", action];
        powerProc.running = true;
    }

    Connections {
        target: Greetd

        function onAuthMessage(message: string, error: bool, responseRequired: bool, echoResponse: bool): void {
            if (!responseRequired) {
                // informational: a non-fatal error, or a hint ("touch the key")
                if (error) auth.failText = message;
                else auth.prompt = message;
                return;
            }
            if (auth.answerPending && !echoResponse) {
                auth.answerPending = false;
                Greetd.respond(auth.buffer);
                auth.buffer = "";
                return;
            }
            // Anything else waits for the next Enter, in PAM's own words.
            auth.answerPending = false;
            auth.buffer = "";
            auth.prompt = message.trim().replace(/:$/, "").toLowerCase();
            auth.echo = echoResponse;
            auth.busy = false;
        }

        function onReadyToLaunch(): void {
            auth.leaving = true; // fade out first, as hyprlock does
            launch.start();
        }

        function onAuthFailure(message: string): void {
            console.warn("greeter: authentication failed:", message);
            auth.reset("authentication failed");
        }

        function onError(error: string): void {
            console.warn("greeter: greetd error:", error);
            auth.reset(error);
        }
    }

    Timer {
        id: launch
        interval: 400 // matches the fade-out in GreeterWindow
        onTriggered: Greetd.launch(Config.session, Config.sessionEnv)
    }

    // hyprlock's fail_timeout
    Timer { id: failClear; interval: 2000; onTriggered: auth.failText = "" }

    Timer {
        id: previewFail
        interval: 600
        onTriggered: auth.reset("authentication failed")
    }

    Process { id: powerProc }
}
