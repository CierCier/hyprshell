pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

Singleton {
    id: root
    readonly property list<Notification> all: server.trackedNotifications.values.filter(n => !n.transient).reverse()
    property list<Notification> toasts: []
    readonly property int count: all.length

    // Takes a toast off the screen. It stays in the observatory unless the sender asked for it not to.
    function hide(n: Notification) {
        drop(n);
        if (n.transient)
            n.expire();
    }
    function drop(n: Notification) {
        toasts = toasts.filter(t => t !== n);
    }
    function clear() {
        toasts = [];
        for (const n of [...server.trackedNotifications.values])
            n.dismiss();
    }
    // Anything can send a notification, so pictures load only from this machine, never from the web.
    // Named icons the theme lacks give "", so the next choice is tried.
    function local(path: string): string {
        const name = path.match(/^image:\/\/icon\/([^?]+)/)?.[1] ?? (path.includes("/") ? "" : path);
        if (name.startsWith("/"))
            return name;
        if (name)
            return name.includes(":") ? "" : Quickshell.iconPath(name, true);
        return /^(\/|file:\/\/|image:\/\/(?!icon\/))/.test(path) ? path : "";
    }
    // Bold, italics, underline and breaks survive; images, links and the rest do not.
    function body(n: Notification): string {
        return n.body.replace(/<(?!\/?(b|i|u|br)\s*\/?>)\/?[a-z][^>]*(>|$)/gi, "").replace(/<(?!\/?(b|i|u|br)\s*\/?>)/gi, "&lt;");
    }
    function icon(n: Notification): string {
        const own = local(n.image) || local(n.appIcon);
        if (own)
            return own;
        const entry = DesktopEntries.heuristicLookup(n.desktopEntry || n.appName);
        return entry ? Quickshell.iconPath(entry.icon, true) : "";
    }

    NotificationServer {
        id: server
        keepOnReload: true
        bodySupported: true
        bodyMarkupSupported: true
        imageSupported: true
        actionsSupported: true
        persistenceSupported: true

        onNotification: n => {
            n.tracked = true;
            n.closed.connect(() => root.drop(n));
            const wanted = !n.lastGeneration && Ui.panel !== "observatory" && (!Prefs.dnd || n.urgency === NotificationUrgency.Critical);
            if (!wanted) {
                if (n.transient)
                    n.expire();
                return;
            }
            const crowd = root.toasts.slice(Prefs.toastCount - 1);
            root.toasts = [n, ...root.toasts.slice(0, Prefs.toastCount - 1)];
            crowd.filter(t => t.transient).forEach(t => t.expire());
        }
    }
}
