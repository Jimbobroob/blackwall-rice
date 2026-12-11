//@ pragma UseQApplication
import QtQuick
import Quickshell
import "bar"
import "launcher"
import "switcher"
import "osd"
import "notifications"
import "widgets"
import "side"
import "pickers"
import "snip"
import "menus"
import "services"
import "fx"

// Rice shell. One scope per monitor, keyed by role (main/side) not port name,
// so a KVM switch just removes and re-adds that monitor's windows.
ShellRoot {
    // touch Reminders at start so due reminders fire even if the drawer is never opened
    readonly property int reminderCount: Reminders.items.length

    // snip toolbar: one instance, picks the focused monitor when opened
    Snip {}
    // window style label (Super+Ctrl+Space): one instance, moves to the monitor it's shown on
    LayoutOsd {}

    Variants {
        model: Quickshell.screens

        delegate: Scope {
            id: scope
            required property var modelData
            readonly property string role: Settings.roleOf(modelData)
            // toasts go to the side monitor; main takes over only when side is away
            readonly property bool notifHost: role === "side" || (role === "main" && !Settings.hasRole("side"))

            LazyLoader { active: scope.role !== ""; WorkspaceGlitch { screen: scope.modelData; role: scope.role } }
            LazyLoader { active: scope.role === "main" && Settings.bar.main_enabled !== false; MainBar { screen: scope.modelData } }
            LazyLoader { active: scope.role === "main"; Launcher { screen: scope.modelData } }
            LazyLoader { active: scope.role === "main"; Switcher { screen: scope.modelData } }
            LazyLoader { active: scope.role === "main"; VolumeOsd { screen: scope.modelData } }
            LazyLoader { active: scope.role === "main"; QuickPanel { screen: scope.modelData } }
            LazyLoader { active: scope.role === "main"; Charms { screen: scope.modelData } }
            LazyLoader { active: scope.role === "main"; Clip { screen: scope.modelData } }
            LazyLoader { active: scope.role === "main"; Prefs { screen: scope.modelData } }
            LazyLoader { active: scope.notifHost; NotificationPopups { screen: scope.modelData } }

            LazyLoader { active: scope.role === "side"; SideBar { screen: scope.modelData } }
            LazyLoader { active: scope.role === "side"; TopDrawer { screen: scope.modelData } }
            LazyLoader { active: scope.role === "side"; Cal { screen: scope.modelData } }
            LazyLoader { active: scope.role === "side"; NetMenu { screen: scope.modelData } }
            LazyLoader { active: scope.role === "side"; BottomDeck { screen: scope.modelData } }
            LazyLoader { active: scope.role === "side"; PowerMenu { screen: scope.modelData } }
            LazyLoader { active: scope.role === "side"; HistoryPanel { screen: scope.modelData } }

            Variants {
                model: scope.role === "main" ? Settings.data.widgets.main : []
                delegate: WidgetHost { required property var modelData; spec: modelData; role: "main"; screen: scope.modelData }
            }
            // spotify / discord widgets arrive in phase 4; WidgetHost ignores ids it has no file for
            Variants {
                model: scope.role === "side" ? Settings.data.widgets.side.filter(w => Settings.sideWidgetIds.includes(w.id)) : []
                delegate: WidgetHost { required property var modelData; spec: modelData; role: "side"; screen: scope.modelData }
            }
        }
    }
}
