package tr.com.lifeos.terazi

import android.app.PendingIntent
import android.app.PictureInPictureParams
import android.app.RemoteAction
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.content.res.Configuration
import android.graphics.drawable.Icon
import android.hardware.usb.UsbDevice
import android.hardware.usb.UsbManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.util.Rational
import android.view.WindowManager
import androidx.core.content.ContextCompat
import com.hoho.android.usbserial.driver.CdcAcmSerialDriver
import com.hoho.android.usbserial.driver.ProbeTable
import com.hoho.android.usbserial.driver.UsbSerialDriver
import com.hoho.android.usbserial.driver.UsbSerialPort
import com.hoho.android.usbserial.driver.UsbSerialProber
import com.hoho.android.usbserial.util.SerialInputOutputManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

/** Terazinin USB portu ve küçük pencere. Baytların anlamını Dart bilir; burası yalnız taşır. */
class MainActivity : FlutterActivity() {
    private companion object {
        const val IZIN = "tr.com.lifeos.terazi.IZIN"
        const val TART = "tr.com.lifeos.terazi.TART"
    }

    private val usb by lazy { getSystemService(Context.USB_SERVICE) as UsbManager }
    private val ana = Handler(Looper.getMainLooper())
    private val isci = Executors.newSingleThreadExecutor()
    private val terazininki = UsbSerialProber(ProbeTable().addProduct(0x04b4, 0x0003, CdcAcmSerialDriver::class.java))
    private var olaylar: EventChannel.EventSink? = null

    // yalnız `isci` değiştirir
    @Volatile private var port: UsbSerialPort? = null
    private var okuyucu: SerialInputOutputManager? = null

    private val alici = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            when (intent.action) {
                UsbManager.ACTION_USB_DEVICE_ATTACHED -> soyle("takildi")
                UsbManager.ACTION_USB_DEVICE_DETACHED -> soyle("cikti")
                IZIN -> soyle("izin", "ok" to intent.getBooleanExtra(UsbManager.EXTRA_PERMISSION_GRANTED, false))
                TART -> soyle("tart")
            }
        }
    }

    private fun soyle(ne: String, vararg ek: Pair<String, Any?>) {
        ana.post { olaylar?.success(mapOf("olay" to ne, *ek)) }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val m = flutterEngine.dartExecutor.binaryMessenger
        EventChannel(m, "terazi/olay").setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) { olaylar = events }
            override fun onCancel(arguments: Any?) { olaylar = null }
        })
        MethodChannel(m, "terazi/usb").setMethodCallHandler(::cagri)
        val f = IntentFilter().apply {
            addAction(UsbManager.ACTION_USB_DEVICE_ATTACHED)
            addAction(UsbManager.ACTION_USB_DEVICE_DETACHED)
            addAction(IZIN)
            addAction(TART)
        }
        ContextCompat.registerReceiver(this, alici, f, ContextCompat.RECEIVER_NOT_EXPORTED)
    }

    override fun onDestroy() {
        runCatching { unregisterReceiver(alici) }
        olaylar = null
        isci.execute(::birak)
        isci.shutdown()
        super.onDestroy()
    }

    private fun surucu(d: UsbDevice): UsbSerialDriver? =
        terazininki.probeDevice(d) ?: UsbSerialProber.getDefaultProber().probeDevice(d)

    private fun aygit(ad: String?): UsbDevice? = usb.deviceList[ad]

    private fun cagri(c: MethodCall, r: MethodChannel.Result) {
        when (c.method) {
            "liste" -> r.success(usb.deviceList.values.filter { surucu(it) != null }.sortedBy { it.deviceName }.map {
                mapOf(
                    "yol" to it.deviceName, "vid" to it.vendorId, "pid" to it.productId,
                    "ad" to listOfNotNull(it.manufacturerName, it.productName).joinToString(" ").trim(),
                    "izin" to usb.hasPermission(it),
                )
            })
            "izin" -> {
                val d = aygit(c.argument("yol")) ?: return r.success(false)
                // sistem yanıtı bu niyetin içine yazar: değişebilir ve yalnız bu uygulamaya
                val bayrak = if (Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0
                usb.requestPermission(d, PendingIntent.getBroadcast(this, 0, Intent(IZIN).setPackage(packageName), bayrak))
                r.success(true)
            }
            "ac" -> {
                val yol = c.argument<String>("yol")
                val hiz = c.argument<Int>("hiz") ?: 9600
                isci.execute {
                    val hata = ac(yol, hiz)
                    ana.post { if (hata == null) r.success(null) else r.error(hata.first, hata.second, null) }
                }
            }
            "yaz" -> {
                val b = c.argument<ByteArray>("bayt")!!
                isci.execute {
                    val hata = runCatching { (port ?: error("kapalı")).write(b, 1000) }.exceptionOrNull()
                    ana.post { if (hata == null) r.success(null) else r.error("port", hata.message, null) }
                }
            }
            "kapat" -> isci.execute { birak(); ana.post { r.success(null) } }
            "ekranAcik" -> {
                val f = WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON
                if (c.arguments == true) window.addFlags(f) else window.clearFlags(f)
                r.success(null)
            }
            "surum" -> r.success(Build.VERSION.SDK_INT)
            "kucult" -> r.success(kucult())
            else -> r.notImplemented()
        }
    }

    /** null: açıldı. Değilse hatanın adı ve ayrıntısı. */
    private fun ac(yol: String?, hiz: Int): Pair<String, String?>? {
        birak()
        val d = aygit(yol) ?: return "yok" to null
        if (!usb.hasPermission(d)) return "izin" to null
        val p = surucu(d)?.ports?.firstOrNull() ?: return "yok" to null
        val bag = usb.openDevice(d) ?: return "mesgul" to null
        try {
            p.open(bag)
        } catch (e: Exception) {
            runCatching { p.close() }
            bag.close()
            return (if (aygit(yol) == null) "yok" else "mesgul") to e.message
        }
        try {
            // 8N1, akış denetimi yok
            p.setParameters(hiz, 8, UsbSerialPort.STOPBITS_1, UsbSerialPort.PARITY_NONE)
        } catch (e: Exception) {
            runCatching { p.close() }
            return "port" to e.message
        }
        // Linux çekirdeği port açılınca bunları kaldırır; bazı teraziler ancak o zaman konuşur
        runCatching { p.dtr = true }
        runCatching { p.rts = true }
        port = p
        okuyucu = SerialInputOutputManager(p, object : SerialInputOutputManager.Listener {
            override fun onNewData(data: ByteArray) { ana.post { if (port === p) olaylar?.success(mapOf("olay" to "veri", "bayt" to data)) } }
            override fun onRunError(e: Exception) { ana.post { if (port === p) soyle("koptu", "hata" to e.message) } }
        }).also { it.start() }
        return null
    }

    private fun birak() {
        val p = port ?: return
        port = null
        okuyucu?.let { it.listener = null; it.stop() }
        okuyucu = null
        runCatching { p.close() }
    }

    // Küçük pencere: satış uygulamasının üstünde durur
    private fun kucult(): Boolean {
        if (!packageManager.hasSystemFeature(PackageManager.FEATURE_PICTURE_IN_PICTURE)) return false
        val tart = PendingIntent.getBroadcast(this, 1, Intent(TART).setPackage(packageName), PendingIntent.FLAG_IMMUTABLE)
        val ad = getString(R.string.tart)
        val p = PictureInPictureParams.Builder()
            .setAspectRatio(Rational(2, 1))
            .setActions(listOf(RemoteAction(Icon.createWithResource(this, R.drawable.simge_tart), ad, ad, tart)))
            .build()
        return runCatching { enterPictureInPictureMode(p) }.getOrDefault(false)
    }

    override fun onPictureInPictureModeChanged(isInPictureInPictureMode: Boolean, newConfig: Configuration) {
        super.onPictureInPictureModeChanged(isInPictureInPictureMode, newConfig)
        soyle("kucuk", "acik" to isInPictureInPictureMode)
    }
}
