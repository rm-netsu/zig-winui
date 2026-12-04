//! uxtheme.dll bindings: visual styles for controls.
//!
//! The `"DarkMode_Explorer"` subapp name enables dark mode rendering for standard
//! controls on Windows 10 1809+ (undocumented, yet widely used value).

const base = @import("base.zig");

const HWND = base.HWND;
const HRESULT = base.HRESULT;

/// Applies a theme subapp name to a window. `sub_id = null` resets the theme.
pub extern "uxtheme" fn SetWindowTheme(
    hwnd: HWND,
    pszSubAppName: ?base.LPCWSTR,
    pszSubIdList: ?base.LPCWSTR,
) callconv(.winapi) HRESULT;

/// Known theme subapp names.
pub const THEME = struct {
    /// Dark theme for BUTTON/EDIT/LISTBOX/ComboBox.
    pub const dark_mode_explorer = "DarkMode_Explorer";
    /// Dark theme for common file dialogs (comdlg32).
    pub const dark_mode_cfd = "DarkMode_CFD";
};
