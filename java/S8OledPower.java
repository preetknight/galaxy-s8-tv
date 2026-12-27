import android.os.IBinder;
import java.lang.reflect.Method;

public class S8OledPower {
    public static void main(String[] args) throws Exception {
        String cmd = (args.length > 0) ? args[0] : "off";
        if ("silent".equalsIgnoreCase(cmd)) {
            lockSilentMode();
            return;
        }
        if ("fixhdmi".equalsIgnoreCase(cmd)) {
            fixHdmiAudio();
            return;
        }
        int mode = ("on".equalsIgnoreCase(cmd) || "2".equals(cmd)) ? 2 : 0;
        Class<?> sc = Class.forName("android.view.SurfaceControl");
        Method getBuiltIn = sc.getDeclaredMethod("getBuiltInDisplay", int.class);
        IBinder token = (IBinder) getBuiltIn.invoke(null, 0);
        if (token == null) return;
        Method setPower = sc.getDeclaredMethod("setDisplayPowerMode", IBinder.class, int.class);
        setPower.invoke(null, token, mode);
    }

    private static Object getAudioService() throws Exception {
        Class<?> sm = Class.forName("android.os.ServiceManager");
        IBinder b = (IBinder) sm.getDeclaredMethod("getService", String.class).invoke(null, "audio");
        if (b == null) return null;
        return Class.forName("android.media.IAudioService$Stub")
                .getDeclaredMethod("asInterface", IBinder.class).invoke(null, b);
    }

    private static void fixHdmiAudio() throws Exception {
        Object audio = getAudioService();
        if (audio == null) return;
        Class<?> iface = audio.getClass();
        // DEVICE_OUT_AUX_DIGITAL (HDMI) = 0x400 (1024), state = 1 (connected)
        Method m = iface.getMethod("setWiredDeviceConnectionState",
                int.class, int.class, String.class, String.class, String.class);
        m.invoke(audio, 0x400, 1, "", "113180674", "android");
        System.out.println("HDMI audio connected (0x400, state=1)");
    }

    private static void lockSilentMode() throws Exception {
        Object audio = getAudioService();
        if (audio == null) return;
        Class<?> iface = audio.getClass();

        Method setVol = null;
        for (Method m : iface.getMethods()) {
            if ("setStreamVolume".equals(m.getName()) && m.getParameterTypes().length == 4) {
                setVol = m;
                break;
            }
        }
        if (setVol != null) {
            int[] zeroStreams = { 1, 2, 4, 5, 8 };
            for (int st : zeroStreams) {
                try { setVol.invoke(audio, st, 0, 0, "android"); } catch (Throwable ignored) {}
            }
            try { setVol.invoke(audio, 3, 15, 0, "android"); } catch (Throwable ignored) {}
        }

        try {
            iface.getMethod("setRingerModeInternal", int.class, String.class).invoke(audio, 0, "android");
        } catch (Throwable ignored) {}
        try {
            iface.getMethod("setRingerModeExternal", int.class, String.class).invoke(audio, 0, "android");
        } catch (Throwable ignored) {}
        System.out.println("Silent mode locked (RINGER_MODE_SILENT=0, HDMI media=15)");
    }
}
