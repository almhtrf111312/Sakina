package com.sakina.app

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager

/** Keeps the Home/TV launcher alias off until the user enables it in settings. */
object LauncherMode {
    private const val PREFS = "sakina_launcher"
    private const val ENABLED = "enabled"
    private const val ALIAS_CLASS = "com.sakina.app.LauncherAlias"

    fun isEnabled(context: Context): Boolean =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getBoolean(ENABLED, false)

    fun setEnabled(context: Context, enabled: Boolean) {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit()
            .putBoolean(ENABLED, enabled)
            .commit()
        apply(context, enabled)
    }

    fun sync(context: Context) {
        apply(context, isEnabled(context))
    }

    fun isDefaultHome(context: Context): Boolean {
        if (!isEnabled(context)) return false
        val homeIntent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        val resolved = context.packageManager.resolveActivity(
            homeIntent,
            PackageManager.MATCH_DEFAULT_ONLY,
        )
        return resolved?.activityInfo?.packageName == context.packageName
    }

    private fun apply(context: Context, enabled: Boolean) {
        val state = if (enabled) {
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED
        } else {
            PackageManager.COMPONENT_ENABLED_STATE_DISABLED
        }
        try {
            context.packageManager.setComponentEnabledSetting(
                ComponentName(context.packageName, ALIAS_CLASS),
                state,
                PackageManager.DONT_KILL_APP,
            )
        } catch (_: Exception) {
        }
    }
}
