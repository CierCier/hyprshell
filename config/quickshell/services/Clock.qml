pragma Singleton
import QtQuick
import Quickshell

Singleton {
    readonly property date now: clock.date
    // Local hours since 1970, so hands driven by it never turn back at midnight.
    function hours(): real {
        return Date.now() / 3600000 - new Date().getTimezoneOffset() / 60;
    }

    // Qt counts "h" to 23 unless it also writes AM or PM.
    readonly property string time: Prefs.clock24 ? Qt.formatTime(now, "HH:mm") : `${(now.getHours() + 11) % 12 + 1}:${Qt.formatTime(now, "mm")}`

    // Age of the moon as a fraction of its cycle: 0 new, 0.5 full.
    readonly property real moon: {
        const days = now.getTime() / 86400000 + 2440587.5 - 2451550.26;
        const cycles = days / 29.530588853;
        return cycles - Math.floor(cycles);
    }
    readonly property string moonName: {
        const names = ["New moon", "Waxing crescent", "First quarter", "Waxing gibbous", "Full moon", "Waning gibbous", "Last quarter", "Waning crescent"];
        return names[Math.round(moon * 8) % 8];
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }
}
