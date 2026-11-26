package app.auburn.providerdemo

import android.app.Activity
import android.os.Bundle
import android.widget.TextView

class MainActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        setContentView(TextView(this).apply {
            setPadding(48, 96, 48, 48)
            textSize = 16f
            text = "Provider demo\n\nServes one run to Auburn through its provider contract. Open Auburn's Providers screen: " +
                "this app appears there, off until you turn it on."
        })
    }
}
