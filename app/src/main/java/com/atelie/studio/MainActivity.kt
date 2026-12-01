package com.atelie.studio

import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.setContent
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.ui.graphics.Color
import androidx.compose.runtime.remember
import com.atelie.studio.feature.editor.state.EditorState
import com.atelie.studio.feature.editor.ui.EditorScreen

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContent {
            MaterialTheme(
                colorScheme = darkColorScheme(
                    background = Color(0xFF14181D),
                    surface = Color(0xFF1E242C),
                    primary = Color(0xFF38594E),
                    onPrimary = Color(0xFFE8EBEF),
                    onBackground = Color(0xFFE8EBEF),
                    onSurface = Color(0xFFE8EBEF),
                ),
            ) {
                val state = remember { EditorState() }
                EditorScreen(state = state)
            }
        }
    }
}
