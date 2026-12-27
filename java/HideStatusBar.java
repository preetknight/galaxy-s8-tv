import android.os.Binder;
import android.os.IBinder;
import java.lang.reflect.Method;

public class HideStatusBar {
    public static void main(String[] args) {
        try {
            String pkg = "com.android.systemui";
            Class<?> sm = Class.forName("android.os.ServiceManager");
            Method getService = sm.getMethod("getService", String.class);
            IBinder binder = (IBinder) getService.invoke(null, "statusbar");
            Class<?> stub = Class.forName("com.android.internal.statusbar.IStatusBarService$Stub");
            Method asInterface = stub.getMethod("asInterface", IBinder.class);
            Object svc = asInterface.invoke(null, binder);

            Binder token = new Binder();
            Method disableForUser = svc.getClass().getMethod(
                    "disableForUser", int.class, IBinder.class, String.class, int.class);
            Method disable2ForUser = svc.getClass().getMethod(
                    "disable2ForUser", int.class, IBinder.class, String.class, int.class);

            // Disable clock, notification icons, system icons, expand, and ticker while keeping navigation intact
            int what1 = 0x009F0000;
            int what2 = 7;
            disableForUser.invoke(svc, what1, token, pkg, 0);
            disable2ForUser.invoke(svc, what2, token, pkg, 0);

            System.out.println("Status bar & clock disabled successfully (what1="
                    + Integer.toHexString(what1) + ")!");
            while (true) {
                Thread.sleep(60000L);
            }
        } catch (Exception e) {
            e.printStackTrace();
        }
    }
}
