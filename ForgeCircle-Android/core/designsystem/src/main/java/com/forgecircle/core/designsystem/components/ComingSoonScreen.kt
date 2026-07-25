package com.forgecircle.core.designsystem.components

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.Construction
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import com.forgecircle.core.designsystem.theme.ForgeCircleSpacing
import com.forgecircle.core.designsystem.theme.ForgeCircleTheme

/**
 * A reusable "coming soon" placeholder screen for routes that don't yet
 * have a full implementation.
 *
 * Shows a top bar with back navigation, a title, an icon, and a description
 * so the user always sees meaningful content instead of a blank screen.
 *
 * @param title       Screen title shown in the top bar.
 * @param description Explanation of what this screen will contain.
 * @param icon        Optional icon to display. Defaults to a construction icon.
 * @param onBack      Callback for the back button.
 */
@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun ComingSoonScreen(
    title: String,
    description: String,
    icon: ImageVector = Icons.Filled.Construction,
    onBack: () -> Unit,
) {
    val colors = ForgeCircleTheme.colors
    Scaffold(
        topBar = {
            TopAppBar(
                title = { Text(title) },
                navigationIcon = {
                    IconButton(onClick = onBack) {
                        Icon(
                            imageVector = Icons.AutoMirrored.Filled.ArrowBack,
                            contentDescription = "Back",
                        )
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(
                    containerColor = colors.primary,
                    titleContentColor = colors.white,
                    navigationIconContentColor = colors.white,
                ),
            )
        },
    ) { innerPadding ->
        Column(
            modifier = Modifier
                .fillMaxSize()
                .padding(innerPadding)
                .padding(ForgeCircleSpacing.xxl),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.Center,
        ) {
            Icon(
                imageVector = icon,
                contentDescription = null,
                tint = colors.primary,
                modifier = Modifier.size(64.dp),
            )
            Spacer(Modifier.height(ForgeCircleSpacing.lg))
            Text(
                text = title,
                style = MaterialTheme.typography.headlineSmall,
                color = colors.textDark,
                textAlign = TextAlign.Center,
            )
            Spacer(Modifier.height(ForgeCircleSpacing.sm))
            Text(
                text = description,
                style = MaterialTheme.typography.bodyMedium,
                color = colors.textLight,
                textAlign = TextAlign.Center,
            )
            Spacer(Modifier.height(ForgeCircleSpacing.xl))
            Text(
                text = "This screen is under development.",
                style = MaterialTheme.typography.bodySmall,
                color = colors.textMuted,
                textAlign = TextAlign.Center,
            )
        }
    }
}
