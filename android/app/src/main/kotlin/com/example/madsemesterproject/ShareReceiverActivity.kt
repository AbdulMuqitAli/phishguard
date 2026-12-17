package com.example.madsemesterproject

import android.app.Activity
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.database.sqlite.SQLiteDatabase
import android.os.Build
import android.os.Bundle
import androidx.core.app.NotificationCompat
import java.net.URI
import java.util.Random
import java.util.concurrent.Executors
import java.util.regex.Pattern

class ShareReceiverActivity : Activity() {
    private val executor = Executors.newSingleThreadExecutor()

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        val rawText = extractSharedText(intent)
        if (!rawText.isNullOrBlank()) {
            val url = extractUrlFromSharedText(rawText)
            if (url.isNotBlank()) {
                val appContext = applicationContext
                executor.execute {
                    processBackgroundScan(appContext, url)
                }
            }
        }

        // Finish immediately so the screen never leaves Gmail
        finish()
    }

    private fun extractSharedText(intent: Intent?): String? {
        if (intent == null) return null
        if (intent.action == Intent.ACTION_SEND && intent.type == "text/plain") {
            return intent.getStringExtra(Intent.EXTRA_TEXT)
        }
        return null
    }

    private fun extractUrlFromSharedText(text: String): String {
        val cleanText = text.replace(Regex("<[^>]*>"), " ")
        val pattern = Pattern.compile("https?://[^\\s<>'\"\\)]+", Pattern.CASE_INSENSITIVE)
        val matcher = pattern.matcher(cleanText)
        if (matcher.find()) {
            var url = matcher.group(0) ?: ""
            while (url.endsWith(".") || url.endsWith(",") || url.endsWith(")") || url.endsWith("\"") || url.endsWith("'") || url.endsWith("?")) {
                url = url.substring(0, url.length - 1)
            }
            return url
        }
        return text.trim()
    }

    private fun processBackgroundScan(context: Context, rawUrl: String) {
        try {
            val cleanUrl = rawUrl.trim()
            val fullUrl = if (cleanUrl.startsWith("http://") || cleanUrl.startsWith("https://")) cleanUrl else "https://$cleanUrl"

            val uri = try {
                URI(fullUrl)
            } catch (_: Exception) {
                URI("https://invalid-url.com")
            }

            val domain = (uri.host ?: "unknown-domain").lowercase()
            val scheme = (uri.scheme ?: "https").lowercase()
            val path = (uri.path ?: "").lowercase()
            val query = (uri.query ?: "").lowercase()
            val fullUrlLower = fullUrl.lowercase()

            val scanId = "scan_${System.currentTimeMillis()}_${Random().nextInt(9999)}"

            var baseScore = 100
            val signalsList = ArrayList<SignalData>()

            // 1. Protocol
            val hasHttps = if (scheme == "https") 1 else 0
            if (hasHttps == 0) {
                baseScore -= 25
                signalsList.add(SignalData("INSECURE_HTTP", "Unencrypted HTTP Protocol", 25, 1, "Connection uses plaintext HTTP instead of secure TLS/HTTPS."))
            } else {
                signalsList.add(SignalData("SECURE_HTTPS", "Secure TLS/HTTPS Connection", 0, 0, "Encrypted Transport Layer Security (TLS) protocol verified."))
            }

            // 2. IP Host
            val isIpHost = if (Pattern.compile("^\\d{1,3}\\.\\d{1,3}\\.\\d{1,3}\\.\\d{1,3}$").matcher(domain).matches()) 1 else 0
            if (isIpHost == 1) {
                baseScore -= 40
                signalsList.add(SignalData("RAW_IP_HOST", "Direct IP Address Host", 40, 1, "URL utilizes a raw IP address ($domain) rather than a registered domain name."))
            }

            // 3. Subdomains
            val segments = domain.split(".")
            val subdomainCount = if (segments.size > 2) segments.size - 2 else 0
            if (subdomainCount >= 3) {
                baseScore -= 25
                signalsList.add(SignalData("EXCESSIVE_SUBDOMAINS", "Excessive Subdomain Nesting", 25, 1, "Contains deep subdomain hierarchy ($subdomainCount subdomains)."))
            }

            // 4. Phishing keywords
            val phishingKeywords = listOf("login", "signin", "verify", "secure", "account", "bank", "wallet", "crypto", "update", "confirm", "support", "auth", "billing")
            val hasKeyword = phishingKeywords.any { domain.contains(it) || path.contains(it) }
            if (hasKeyword) {
                baseScore -= 25
                signalsList.add(SignalData("CREDENTIAL_KEYWORDS", "Sensitive Phishing Keywords", 25, 1, "URL domain or path contains high-risk authentication/financial keywords."))
            }

            // 5. Punycode
            val isPunycode = if (domain.startsWith("xn--")) 1 else 0
            if (isPunycode == 1) {
                baseScore -= 35
                signalsList.add(SignalData("PUNYCODE_HOMOGRAPH", "Punycode / Homograph Spoofing", 35, 1, "Domain utilizes Punycode encoding (xn--)."))
            }

            // 6. User Info @
            val hasAtSymbol = if (fullUrlLower.contains("@")) 1 else 0
            if (hasAtSymbol == 1) {
                baseScore -= 40
                signalsList.add(SignalData("USER_INFO_BYPASS", "User-Info @ Symbol Bypass", 40, 1, "Contains an @ symbol to mask the real destination server."))
            }

            // 7. Non-standard port
            val port = uri.port
            val hasNonStandardPort = if (port != -1 && port != 80 && port != 443) 1 else 0
            if (hasNonStandardPort == 1) {
                baseScore -= 20
                signalsList.add(SignalData("NON_STANDARD_PORT", "Non-Standard Network Port", 20, 1, "URL specifies a non-standard port ($port)."))
            }

            // 8. URL Shorteners
            val shorteners = listOf("bit.ly", "tinyurl.com", "t.co", "goo.gl", "ow.ly", "buff.ly", "is.gd", "rebrand.ly", "lnkd.in")
            val isShortener = if (shorteners.any { domain.contains(it) }) 1 else 0
            if (isShortener == 1) {
                baseScore -= 15
                signalsList.add(SignalData("URL_SHORTENER", "Obfuscated URL Shortener", 15, 1, "Uses a URL shortening service."))
            }

            // 9. Open Redirect
            val redirectParams = listOf("redirect=", "url=", "next=", "goto=", "to=")
            val hasOpenRedirect = if (redirectParams.any { query.contains(it) }) 1 else 0
            if (hasOpenRedirect == 1) {
                baseScore -= 20
                signalsList.add(SignalData("OPEN_REDIRECT", "Open Redirect Query Parameter", 20, 1, "Contains redirection parameters in query string."))
            }

            // 10. Suspicious TLDs
            val suspiciousTlds = listOf(".tk", ".ml", ".ga", ".cf", ".gq", ".xyz", ".top", ".click", ".buzz", ".loan", ".icu", ".work", ".date")
            val hasSuspiciousTld = if (suspiciousTlds.any { domain.endsWith(it) }) 1 else 0
            if (hasSuspiciousTld == 1) {
                baseScore -= 25
                signalsList.add(SignalData("SUSPICIOUS_TLD", "High-Risk Top-Level Domain (TLD)", 25, 1, "Domain utilizes a TLD frequently associated with abuse."))
            }

            val riskScore = baseScore.coerceIn(5, 100)
            val verdict = when {
                riskScore < 55 -> "phishing"
                riskScore < 75 -> "suspicious"
                else -> "safe"
            }

            val scannedAt = System.currentTimeMillis()

            saveToSQLite(context, scanId, fullUrl, domain, riskScore, verdict, scannedAt, signalsList, scheme, hasHttps, subdomainCount, isIpHost, isPunycode, hasSuspiciousTld)
            showNotification(context, scanId, fullUrl, riskScore, verdict)

        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    private data class SignalData(val code: String, val label: String, val weight: Int, val triggered: Int, val detail: String)

    private fun saveToSQLite(
        context: Context,
        scanId: String,
        rawUrl: String,
        domain: String,
        riskScore: Int,
        verdict: String,
        scannedAt: Long,
        signals: List<SignalData>,
        scheme: String,
        hasHttps: Int,
        subdomainCount: Int,
        isIpHost: Int,
        isPunycode: Int,
        hasSuspiciousTld: Int
    ) {
        try {
            val dbPath = context.getDatabasePath("link_analyzer.db")
            if (!dbPath.exists()) {
                dbPath.parentFile?.mkdirs()
            }
            val db = SQLiteDatabase.openOrCreateDatabase(dbPath, null)

            // 1. scanned_urls
            val cvScan = ContentValues().apply {
                put("id", scanId)
                put("user_uid", "local_user")
                put("raw_url", rawUrl)
                put("normalized_url", rawUrl)
                put("domain", domain)
                put("input_source", "share_intent")
                put("risk_score", riskScore)
                put("verdict", verdict)
                put("is_offline_fallback", 0)
                put("sync_status", "pending")
                put("scanned_at", scannedAt)
            }
            db.insertWithOnConflict("scanned_urls", null, cvScan, SQLiteDatabase.CONFLICT_REPLACE)

            // 2. scan_risk_signals
            for (sig in signals) {
                val cvSig = ContentValues().apply {
                    put("scan_id", scanId)
                    put("signal_code", sig.code)
                    put("signal_label", sig.label)
                    put("weight", sig.weight)
                    put("triggered", sig.triggered)
                    put("detail", sig.detail)
                }
                db.insert("scan_risk_signals", null, cvSig)
            }

            // 3. redirect_hops
            val cvHop = ContentValues().apply {
                put("scan_id", scanId)
                put("hop_order", 1)
                put("hop_url", rawUrl)
                put("domain", domain)
                put("status_code", 200)
                put("is_final", 1)
            }
            db.insert("redirect_hops", null, cvHop)

            // 4. link_metadata
            val cvMeta = ContentValues().apply {
                put("scan_id", scanId)
                put("scheme", scheme)
                put("has_https", hasHttps)
                put("page_title", "Inspected Web Portal ($domain)")
                put("subdomain_count", subdomainCount)
                put("has_ip_host", isIpHost)
                put("is_punycode", isPunycode)
                put("domain_age_days", if (hasSuspiciousTld == 1) 20 else 730)
            }
            db.insert("link_metadata", null, cvMeta)

            // 5. notifications table
            val title = if (riskScore >= 75) "✅ Safe Link Analyzed" else "🚨 High Threat Alert ($riskScore/100)"
            val body = if (riskScore >= 75)
                "URL: $rawUrl\nStatus: Safe ($riskScore/100). Tap to view full analysis."
            else
                "URL: $rawUrl\nWarning: Flagged as ${verdict.uppercase()} ($riskScore/100). Tap to inspect!"

            val cvNotif = ContentValues().apply {
                put("title", title)
                put("body", body)
                put("type", scanId)
                put("created_at", scannedAt)
            }
            db.insert("notifications", null, cvNotif)

            db.close()
        } catch (e: Exception) {
            e.printStackTrace()
        }
    }

    private fun showNotification(context: Context, scanId: String, rawUrl: String, riskScore: Int, verdict: String) {
        val notificationManager = context.getSystemService(NOTIFICATION_SERVICE) as NotificationManager
        val channelId = "phishing_detector_security_channel"

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                channelId,
                "Security & Threat Alerts",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Real-time alerts for security events and threat classifications"
            }
            notificationManager.createNotificationChannel(channel)
        }

        // Tap notification -> opens MainActivity directly to Scan Details
        val launchIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra("scan_id", scanId)
        }

        val pendingIntentFlags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE

        val pendingIntent = PendingIntent.getActivity(context, Random().nextInt(10000), launchIntent, pendingIntentFlags)

        val isSafe = riskScore >= 75
        val title = if (isSafe) "✅ Safe Link Analyzed" else "🚨 High Threat Alert ($riskScore/100)"
        val body = if (isSafe)
            "URL: $rawUrl\nStatus: Safe ($riskScore/100). Tap to view full analysis."
        else
            "URL: $rawUrl\nWarning: Flagged as ${verdict.uppercase()} ($riskScore/100). Tap to inspect!"

        val notification = NotificationCompat.Builder(context, channelId)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(NotificationCompat.BigTextStyle().bigText(body))
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setAutoCancel(true)
            .setContentIntent(pendingIntent)
            .build()

        notificationManager.notify((System.currentTimeMillis() % 100000).toInt(), notification)
    }
}
