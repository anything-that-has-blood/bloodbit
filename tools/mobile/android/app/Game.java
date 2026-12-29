package org.bloodbit;

import android.content.pm.ApplicationInfo;
import android.content.pm.PackageManager;
import android.content.res.AssetFileDescriptor;
import android.os.Bundle;
import android.system.ErrnoException;
import android.system.Os;
import java.io.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import org.libsdl.app.SDLActivity;

public final class Game extends SDLActivity {
    static volatile boolean inFront;

    @Override protected void onResume() { super.onResume(); inFront = true; Shop.back(); }
    @Override protected void onPause() { inFront = false; super.onPause(); }

    private static void remove(File old) {
        File[] children = old.listFiles();
        if (children != null) for (File child : children) remove(child);
        old.delete();
    }

    /** The files of the game lie where no backup takes them, because the app brings them again. Only a new version unpacks them, and then those of the last one go. */
    private File unpacked() throws IOException {
        File folder = new File(getNoBackupFilesDir(), "game"), sign = new File(getNoBackupFilesDir(), "game.txt");
        try {
            String version = getPackageManager().getPackageInfo(getPackageName(), 0).lastUpdateTime + " " + getPackageCodePath();
            if (sign.exists() && version.equals(new String(Files.readAllBytes(sign.toPath()), StandardCharsets.UTF_8))) return folder;
            sign.delete();
            remove(folder);
            remove(new File(getFilesDir(), "game"));
            unpack("game");
            Files.write(sign.toPath(), version.getBytes(StandardCharsets.UTF_8));
        } catch (PackageManager.NameNotFoundException impossible) {
            throw new IOException(impossible);
        }
        return folder;
    }

    /** Packed files stay in the file of the app, and the game reads their parts there: `packages/host/supply.blood` takes the first byte and the path from here. False when they lie there compressed. */
    private boolean stays(String path, File target) throws IOException {
        if (!path.endsWith(".parts")) return false;
        try (AssetFileDescriptor inside = getAssets().openFd(path)) {
            String place = inside.getStartOffset() + " " + Os.readlink("/proc/self/fd/" + inside.getParcelFileDescriptor().getFd());
            Files.write(new File(target.getPath() + ".in").toPath(), place.getBytes(StandardCharsets.UTF_8));
            return true;
        } catch (FileNotFoundException | ErrnoException compressed) {
            return false;
        }
    }

    private void unpack(String path) throws IOException {
        File target = new File(getNoBackupFilesDir(), path);
        String[] children = getAssets().list(path);
        if (children.length != 0) {
            if (!target.isDirectory() && !target.mkdirs()) throw new IOException(path);
            for (String child : children) unpack(path + "/" + child);
        } else if (!stays(path, target)) {
            try (InputStream input = getAssets().open(path);
                 OutputStream output = new FileOutputStream(target)) {
                byte[] buffer = new byte[65536];
                int count;
                while ((count = input.read(buffer)) != -1) output.write(buffer, 0, count);
            }
        }
    }

    /** `adb shell am start --es BLOODBIT_MEASURE 1` is an environment variable of the game. Other apps can start this one too, so an app for players does not listen. */
    private void takeVariables() {
        Bundle given = getIntent().getExtras();
        if (given == null || (getApplicationInfo().flags & ApplicationInfo.FLAG_DEBUGGABLE) == 0) return;
        for (String name : given.keySet()) {
            String value = given.getString(name);
            if (name.startsWith("BLOODBIT_") && value != null) nativeSetenv(name, value);
        }
    }

    @Override protected void onCreate(Bundle state) {
        File folder;
        try {
            folder = unpacked();
        } catch (IOException error) {
            throw new IllegalStateException("Cannot unpack game", error);
        }
        super.onCreate(state);
        takeVariables();
        nativeSetenv("BLOODBIT_APP_FOLDER", folder.getPath());
        nativeSetenv("BLOODBIT_STORE_FOLDER", new File(getNoBackupFilesDir(), "store").getPath());
        Shop.start(this);
    }
}
