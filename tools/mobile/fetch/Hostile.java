package org.bloodbit;

import java.io.File;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.InetAddress;
import java.net.ServerSocket;
import java.net.Socket;
import java.nio.charset.StandardCharsets;
import java.nio.file.Files;
import java.util.Arrays;

/** A server of its own answers as a bad one can: too long, too short, other bytes, other addresses, never. `run.sh` starts it. */
final class Hostile {
    private static final byte[] FILE = new byte[300000];
    private static int faults, count, port;
    private static volatile String asked = "";
    private static File folder;

    private static void say(OutputStream to, String head) throws IOException { to.write((head + "\r\n\r\n").getBytes(StandardCharsets.US_ASCII)); }

    private static void answer(Socket line) {
        try (line) {
            InputStream input = line.getInputStream();
            StringBuilder head = new StringBuilder();
            while (head.indexOf("\r\n\r\n") < 0) { int one = input.read(); if (one < 0) return; head.append((char) one); }
            asked = head.toString();
            String path = asked.split(" ")[1];
            OutputStream output = line.getOutputStream();
            String length = "HTTP/1.1 200 OK\r\nConnection: close\r\nContent-Length: ";
            if (path.startsWith("/moved")) {
                int left = Integer.parseInt(path.substring(6));
                say(output, "HTTP/1.1 302 Found\r\nConnection: close\r\nContent-Length: 0\r\nLocation: " + (left == 0 ? "/plain" : "/moved" + (left - 1)));
            }
            switch (path) {
                case "/plain" -> { say(output, length + FILE.length); output.write(FILE); }
                case "/ranges" -> { say(output, "HTTP/1.1 206 Partial Content\r\nConnection: close\r\nContent-Range: bytes 1000-1999/300000\r\nContent-Length: 1000"); output.write(FILE, 1000, 1000); }
                case "/other" -> { say(output, "HTTP/1.1 206 Partial Content\r\nConnection: close\r\nContent-Range: bytes 0-999/300000\r\nContent-Length: 1000"); output.write(FILE, 0, 1000); }
                case "/more" -> { say(output, "HTTP/1.1 206 Partial Content\r\nConnection: close\r\nContent-Range: bytes 1000-1999/300000"); while (true) output.write(FILE); }
                case "/endless" -> { say(output, "HTTP/1.1 200 OK\r\nConnection: close"); while (true) output.write(FILE); }
                case "/boast" -> { say(output, length + "99999999999999"); output.write(FILE); }
                case "/short" -> { say(output, length + "300000"); output.write(FILE, 0, 5000); }
                case "/none" -> { say(output, "HTTP/1.1 404 Not Found\r\nConnection: close\r\nContent-Length: 4"); output.write(FILE, 0, 4); }
                case "/noise" -> output.write(FILE);
                case "/silent" -> Thread.sleep(60000);
                case "/drip" -> { say(output, length + "300000"); while (true) { output.write(1); output.flush(); Thread.sleep(50); } }
                case "/crawl" -> { while (true) { output.write('H'); output.flush(); Thread.sleep(50); } }
                case "/file" -> say(output, "HTTP/1.1 302 Found\r\nConnection: close\r\nContent-Length: 0\r\nLocation: file:///etc/passwd");
                case "/open" -> say(output, "HTTP/1.1 302 Found\r\nConnection: close\r\nContent-Length: 0\r\nLocation: http://192.0.2.1/plain");
                case "/user" -> say(output, "HTTP/1.1 302 Found\r\nConnection: close\r\nContent-Length: 0\r\nLocation: http://me:word@localhost:" + port + "/plain");
                default -> {}
            }
            output.flush();
        } catch (IOException | InterruptedException gone) {
            // The other side closed the line, as it should.
        }
    }

    private record Got(String said, byte[] bytes, long millis) {}

    private static Got ask(String address, long at, long size, long most, boolean moves, boolean free, boolean pays) throws Exception {
        File to = new File(folder, "to" + ++count), answer = new File(folder, "answer" + count);
        long begin = System.nanoTime();
        new Fetch(address, to.getPath(), answer.getPath(), at, size, most, 1, moves, free, () -> pays).begin();
        while (answer.length() < 3) { Thread.sleep(5); if (System.nanoTime() - begin > 20_000_000_000L) return new Got("nothing", null, 20000); }
        return new Got(Files.readString(answer.toPath()), to.exists() ? Files.readAllBytes(to.toPath()) : null, (System.nanoTime() - begin) / 1000000);
    }

    private static void want(String what, boolean good, Got got) {
        if (!good) faults++;
        System.out.println((good ? "ok      " : "WRONG   ") + what + ": " + got.said + ", " + (got.bytes == null ? "no file" : got.bytes.length + " bytes"));
    }

    private static byte[] part(int from, int to) { return Arrays.copyOfRange(FILE, from, to); }

    public static void main(String[] words) throws Exception {
        folder = new File(words[0]);
        for (int i = 0; i < FILE.length; i++) FILE[i] = (byte) (i * 31 + i / 251);
        ServerSocket door = new ServerSocket(0, 50, InetAddress.getLoopbackAddress());
        port = door.getLocalPort();
        Thread server = new Thread(() -> { while (true) try { Socket one = door.accept(); new Thread(() -> answer(one)).start(); } catch (IOException over) { return; } });
        server.setDaemon(true);
        server.start();
        String here = "http://127.0.0.1:" + port;
        Fetch.longest = 3000;

        Got got = ask(here + "/plain", 0, 0, 300000, true, false, true);
        want("a whole file", got.said.equals("200") && Arrays.equals(got.bytes, FILE), got);
        String said = asked.toLowerCase();
        want("the server learns nothing of the phone", said.contains("user-agent: bloodbit\r\n") && !said.contains("java") && !said.contains("range:"), got);
        got = ask(here + "/ranges", 1000, 1000, 0, true, false, false);
        want("some bytes", got.said.equals("206") && Arrays.equals(got.bytes, part(1000, 2000)) && asked.contains("Range: bytes=1000-1999\r\n"), got);
        got = ask(here + "/plain", 1000, 1000, 0, true, false, false);
        want("some bytes of a server without ranges", got.said.equals("200") && Arrays.equals(got.bytes, part(1000, 2000)), got);
        got = ask(here + "/other", 1000, 1000, 0, true, false, false);
        want("other bytes than asked", got.said.equals("000") && got.bytes == null, got);
        got = ask(here + "/more", 1000, 1000, 0, true, false, false);
        want("more bytes than asked", got.said.equals("206") && got.bytes.length == 1000, got);
        got = ask(here + "/ranges", 0, 0, 300000, true, false, false);
        want("a part for a whole", got.said.equals("000") && got.bytes == null, got);
        for (String path : new String[] {"/plain", "/endless", "/boast"}) {
            got = ask(here + path, 0, 0, 65536, true, false, false);
            want("too long " + path, got.said.equals("000") && got.bytes == null, got);
        }
        got = ask(here + "/short", 0, 0, 300000, true, false, false);
        want("shorter than it said", got.said.equals("000") && got.bytes == null, got);
        got = ask(here + "/short", 1000, 9000, 0, true, false, false);
        want("some bytes that end too early", got.said.equals("000") && got.bytes.length == 4000, got);
        got = ask(here + "/none", 0, 0, 1000, true, false, false);
        want("not there", got.said.equals("404") && got.bytes == null, got);
        got = ask(here + "/noise", 0, 0, 1000, true, false, false);
        want("no answer of a server at all", got.said.equals("000") && got.bytes == null, got);
        got = ask(here + "/silent", 0, 0, 1000, true, false, false);
        want("silence", got.said.equals("000") && got.millis < 2500, got);
        for (String path : new String[] {"/drip", "/crawl"}) {
            got = ask(here + path, 0, 0, 300000, true, false, false);
            want("a byte now and then " + path, got.said.equals("000") && got.bytes == null && got.millis < 5000, got);
        }
        got = ask(here + "/moved4", 0, 0, 300000, true, false, false);
        want("moved five times", got.said.equals("200") && Arrays.equals(got.bytes, FILE), got);
        got = ask(here + "/moved5", 0, 0, 300000, true, false, false);
        want("moved too often", got.said.equals("000") && got.bytes == null, got);
        got = ask(here + "/moved0", 0, 0, 300000, false, false, false);
        want("moved where nobody may follow", got.said.equals("302") && got.bytes == null, got);
        for (String path : new String[] {"/file", "/open", "/user"}) {
            got = ask(here + path, 0, 0, 300000, true, false, false);
            want("moved to a bad address " + path, got.said.equals("000") && got.bytes == null, got);
        }
        for (String address : new String[] {"http://example.org/", "file:///etc/passwd", "ftp://localhost/a", "https://me:word@localhost/", "http://localhost.example.org/", "nothing"}) {
            got = ask(address, 0, 0, 1000, true, false, false);
            want("the address " + address, got.said.equals("000") && got.bytes == null && got.millis < 1000, got);
        }
        got = ask(here + "/plain", 0, 0, 300000, true, true, true);
        want("a network that costs", got.said.equals("pay") && got.bytes == null, got);
        got = ask(here + "/plain", 0, 0, 300000, true, true, false);
        want("a free network", got.said.equals("200"), got);

        Fetch.longest = 60000;
        File to = new File(folder, "stopped"), answer = new File(folder, "stopped.answer");
        new Fetch(here + "/drip", to.getPath(), answer.getPath(), 0, 0, 300000, 9, true, false, () -> false).begin();
        while (to.length() == 0 && count++ < 100000) Thread.sleep(5);
        boolean began = to.exists();
        Fetch.stop(to.getPath());
        Thread.sleep(500);
        want("stopped", began && !to.exists() && !answer.exists(), new Got("none", null, 0));
        if (faults > 0) { System.out.println(faults + " wrong"); System.exit(1); }
    }
}
