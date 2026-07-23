package org.gradle.wrapper;

import java.io.BufferedInputStream;
import java.io.BufferedOutputStream;
import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.channels.FileChannel;
import java.nio.channels.FileLock;
import java.nio.file.DirectoryStream;
import java.nio.file.FileVisitResult;
import java.nio.file.Files;
import java.nio.file.Path;
import java.nio.file.Paths;
import java.nio.file.SimpleFileVisitor;
import java.nio.file.StandardCopyOption;
import java.nio.file.attribute.BasicFileAttributes;
import java.nio.file.attribute.PosixFilePermission;
import java.security.CodeSource;
import java.security.MessageDigest;
import java.security.NoSuchAlgorithmException;
import java.time.Duration;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.EnumSet;
import java.util.HexFormat;
import java.util.List;
import java.util.Locale;
import java.util.Properties;
import java.util.Set;
import java.util.UUID;
import java.util.concurrent.TimeUnit;
import java.util.zip.ZipEntry;
import java.util.zip.ZipInputStream;

/**
 * Small, self-contained Gradle bootstrapper for Qinghe Ledger.
 *
 * <p>It deliberately implements only the behaviour this project needs:
 * reading gradle-wrapper.properties, downloading the pinned distribution,
 * verifying distributionSha256Sum, extracting it safely, caching it under
 * GRADLE_USER_HOME and launching Gradle with the original command arguments.</p>
 *
 * <p>The source is included so the bootstrap JAR is auditable and can be
 * rebuilt with any JDK 17+ using android/gradle/rebuild-wrapper.*.</p>
 */
public final class GradleWrapperMain {
  private static final int BUFFER_SIZE = 64 * 1024;
  private static final int DOWNLOAD_ATTEMPTS = 3;

  private GradleWrapperMain() {}

  public static void main(String[] args) {
    try {
      Path wrapperJar = locateOwnJar();
      Path wrapperDir = wrapperJar.getParent();
      Path androidRoot = wrapperDir.getParent().getParent();
      Path propertiesFile = wrapperDir.resolve("gradle-wrapper.properties");
      Properties properties = loadProperties(propertiesFile);

      String distributionUrl = required(properties, "distributionUrl");
      String distributionSha256 = required(properties, "distributionSha256Sum")
          .trim().toLowerCase(Locale.ROOT);
      validateSha256(distributionSha256);

      Path gradleHome = provisionDistribution(distributionUrl, distributionSha256);
      int exit = launchGradle(gradleHome, androidRoot, args);
      System.exit(exit);
    } catch (Exception error) {
      System.err.println("\nQinghe Gradle bootstrap failed: " + error.getMessage());
      error.printStackTrace(System.err);
      System.exit(1);
    }
  }

  private static Path locateOwnJar() throws Exception {
    CodeSource source = GradleWrapperMain.class.getProtectionDomain().getCodeSource();
    if (source == null || source.getLocation() == null) {
      throw new IOException("Cannot determine the wrapper JAR location.");
    }
    Path path = Paths.get(source.getLocation().toURI()).toAbsolutePath().normalize();
    if (!Files.isRegularFile(path)) {
      throw new IOException("Expected to run from gradle-wrapper.jar, got: " + path);
    }
    return path;
  }

  private static Properties loadProperties(Path file) throws IOException {
    if (!Files.isRegularFile(file)) {
      throw new IOException("Missing " + file);
    }
    Properties result = new Properties();
    try (InputStream input = Files.newInputStream(file)) {
      result.load(input);
    }
    return result;
  }

  private static String required(Properties properties, String key) {
    String value = properties.getProperty(key);
    if (value == null || value.isBlank()) {
      throw new IllegalArgumentException("Missing required wrapper property: " + key);
    }
    return value.trim();
  }

  private static void validateSha256(String value) {
    if (!value.matches("[0-9a-f]{64}")) {
      throw new IllegalArgumentException("distributionSha256Sum must be 64 lowercase hex characters.");
    }
  }

  private static Path provisionDistribution(String url, String expectedSha256) throws Exception {
    URI uri = URI.create(url);
    String archiveName = Paths.get(uri.getPath()).getFileName().toString();
    if (!archiveName.endsWith(".zip")) {
      throw new IllegalArgumentException("Only ZIP Gradle distributions are supported: " + archiveName);
    }

    String distributionId = archiveName.substring(0, archiveName.length() - 4);
    String urlHash = sha256(url.getBytes(java.nio.charset.StandardCharsets.UTF_8)).substring(0, 16);
    Path userHome = resolveGradleUserHome();
    Path cacheRoot = userHome.resolve("wrapper").resolve("dists")
        .resolve(distributionId).resolve(urlHash);
    Path installRoot = cacheRoot.resolve("install");
    Path archive = cacheRoot.resolve(archiveName);
    Path completeMarker = installRoot.resolve(".qinghe-complete");
    Files.createDirectories(cacheRoot);

    Path lockPath = cacheRoot.resolve(".qinghe-install.lock");
    try (FileChannel channel = FileChannel.open(lockPath,
        java.nio.file.StandardOpenOption.CREATE,
        java.nio.file.StandardOpenOption.WRITE);
        FileLock ignored = channel.lock()) {
      Path existing = findGradleHome(installRoot);
      if (existing != null && Files.isRegularFile(completeMarker)) {
        return existing;
      }

      if (Files.exists(installRoot)) {
        deleteRecursively(installRoot);
      }

      if (!Files.isRegularFile(archive) || !expectedSha256.equals(sha256(archive))) {
        Files.deleteIfExists(archive);
        downloadWithRetries(uri, archive, expectedSha256);
      }

      Path temporary = cacheRoot.resolve("unpack-" + UUID.randomUUID());
      Files.createDirectories(temporary);
      try {
        extractZipSafely(archive, temporary);
        Path extractedHome = findGradleHome(temporary);
        if (extractedHome == null) {
          throw new IOException("Downloaded archive does not contain a Gradle installation.");
        }

        Files.move(temporary, installRoot, StandardCopyOption.ATOMIC_MOVE);
      } catch (java.nio.file.AtomicMoveNotSupportedException unsupported) {
        Files.move(temporary, installRoot);
      } finally {
        if (Files.exists(temporary)) {
          deleteRecursively(temporary);
        }
      }

      Path installed = findGradleHome(installRoot);
      if (installed == null) {
        throw new IOException("Gradle extraction completed but executable was not found.");
      }
      makeExecutable(installed.resolve("bin").resolve("gradle"));
      Files.writeString(completeMarker,
          "distribution=" + url + System.lineSeparator()
              + "sha256=" + expectedSha256 + System.lineSeparator(),
          java.nio.charset.StandardCharsets.UTF_8,
          java.nio.file.StandardOpenOption.CREATE,
          java.nio.file.StandardOpenOption.TRUNCATE_EXISTING);
      return installed;
    }
  }

  private static Path resolveGradleUserHome() {
    String configured = System.getenv("GRADLE_USER_HOME");
    if (configured != null && !configured.isBlank()) {
      return Paths.get(configured).toAbsolutePath().normalize();
    }
    return Paths.get(System.getProperty("user.home"), ".gradle")
        .toAbsolutePath().normalize();
  }

  private static void downloadWithRetries(URI uri, Path destination, String expectedSha256)
      throws Exception {
    Exception last = null;
    for (int attempt = 1; attempt <= DOWNLOAD_ATTEMPTS; attempt++) {
      Path part = destination.resolveSibling(destination.getFileName() + ".part");
      Files.deleteIfExists(part);
      try {
        System.out.println("Downloading pinned Gradle distribution (attempt " + attempt + "/"
            + DOWNLOAD_ATTEMPTS + ")...");
        HttpClient client = HttpClient.newBuilder()
            .connectTimeout(Duration.ofSeconds(30))
            .followRedirects(HttpClient.Redirect.NORMAL)
            .build();
        HttpRequest request = HttpRequest.newBuilder(uri)
            .timeout(Duration.ofMinutes(20))
            .header("User-Agent", "Qinghe-Ledger-Gradle-Bootstrap/1.0")
            .GET()
            .build();
        HttpResponse<InputStream> response = client.send(request,
            HttpResponse.BodyHandlers.ofInputStream());
        if (response.statusCode() < 200 || response.statusCode() >= 300) {
          throw new IOException("HTTP " + response.statusCode() + " while downloading " + uri);
        }
        try (InputStream input = new BufferedInputStream(response.body());
            OutputStream output = new BufferedOutputStream(Files.newOutputStream(part))) {
          input.transferTo(output);
        }
        String actual = sha256(part);
        if (!expectedSha256.equals(actual)) {
          throw new IOException("Gradle distribution checksum mismatch. Expected "
              + expectedSha256 + ", got " + actual);
        }
        Files.move(part, destination, StandardCopyOption.REPLACE_EXISTING,
            StandardCopyOption.ATOMIC_MOVE);
        return;
      } catch (Exception error) {
        last = error;
        Files.deleteIfExists(part);
        if (attempt < DOWNLOAD_ATTEMPTS) {
          Thread.sleep(TimeUnit.SECONDS.toMillis(attempt * 2L));
        }
      }
    }
    throw new IOException("Unable to download verified Gradle distribution after retries.", last);
  }

  private static void extractZipSafely(Path archive, Path destination) throws IOException {
    Path normalizedDestination = destination.toAbsolutePath().normalize();
    try (ZipInputStream zip = new ZipInputStream(
        new BufferedInputStream(Files.newInputStream(archive)))) {
      ZipEntry entry;
      byte[] buffer = new byte[BUFFER_SIZE];
      while ((entry = zip.getNextEntry()) != null) {
        Path output = normalizedDestination.resolve(entry.getName()).normalize();
        if (!output.startsWith(normalizedDestination)) {
          throw new IOException("Blocked unsafe ZIP entry: " + entry.getName());
        }
        if (entry.isDirectory()) {
          Files.createDirectories(output);
        } else {
          Files.createDirectories(output.getParent());
          try (OutputStream target = new BufferedOutputStream(Files.newOutputStream(output))) {
            int read;
            while ((read = zip.read(buffer)) >= 0) {
              if (read > 0) {
                target.write(buffer, 0, read);
              }
            }
          }
        }
        zip.closeEntry();
      }
    }
  }

  private static Path findGradleHome(Path root) throws IOException {
    if (!Files.isDirectory(root)) {
      return null;
    }
    Path direct = executableWithin(root);
    if (direct != null) {
      return root;
    }
    try (DirectoryStream<Path> children = Files.newDirectoryStream(root)) {
      for (Path child : children) {
        if (Files.isDirectory(child) && executableWithin(child) != null) {
          return child;
        }
      }
    }
    return null;
  }

  private static Path executableWithin(Path home) {
    Path unix = home.resolve("bin").resolve("gradle");
    Path windows = home.resolve("bin").resolve("gradle.bat");
    return Files.isRegularFile(unix) ? unix : (Files.isRegularFile(windows) ? windows : null);
  }

  private static void makeExecutable(Path script) {
    try {
      Set<PosixFilePermission> permissions = Files.getPosixFilePermissions(script);
      permissions = EnumSet.copyOf(permissions);
      permissions.add(PosixFilePermission.OWNER_EXECUTE);
      permissions.add(PosixFilePermission.GROUP_EXECUTE);
      permissions.add(PosixFilePermission.OTHERS_EXECUTE);
      Files.setPosixFilePermissions(script, permissions);
    } catch (UnsupportedOperationException | IOException ignored) {
      script.toFile().setExecutable(true, false);
    }
  }

  private static int launchGradle(Path gradleHome, Path androidRoot, String[] args)
      throws IOException, InterruptedException {
    boolean windows = System.getProperty("os.name", "").toLowerCase(Locale.ROOT).contains("win");
    Path executable = gradleHome.resolve("bin").resolve(windows ? "gradle.bat" : "gradle");
    if (!Files.isRegularFile(executable)) {
      throw new IOException("Gradle executable is missing: " + executable);
    }

    List<String> command = new ArrayList<>();
    if (windows) {
      command.add("cmd.exe");
      command.add("/d");
      command.add("/c");
    }
    command.add(executable.toString());
    java.util.Collections.addAll(command, args);

    ProcessBuilder builder = new ProcessBuilder(command)
        .directory(androidRoot.toFile())
        .inheritIO();
    Process process = builder.start();
    return process.waitFor();
  }

  private static String sha256(Path file) throws IOException {
    MessageDigest digest = newSha256();
    try (InputStream input = new BufferedInputStream(Files.newInputStream(file))) {
      byte[] buffer = new byte[BUFFER_SIZE];
      int read;
      while ((read = input.read(buffer)) >= 0) {
        if (read > 0) {
          digest.update(buffer, 0, read);
        }
      }
    }
    return HexFormat.of().formatHex(digest.digest());
  }

  private static String sha256(byte[] value) {
    MessageDigest digest = newSha256();
    return HexFormat.of().formatHex(digest.digest(value));
  }

  private static MessageDigest newSha256() {
    try {
      return MessageDigest.getInstance("SHA-256");
    } catch (NoSuchAlgorithmException impossible) {
      throw new IllegalStateException("JDK does not provide SHA-256.", impossible);
    }
  }

  private static void deleteRecursively(Path root) throws IOException {
    if (!Files.exists(root)) {
      return;
    }
    Files.walkFileTree(root, new SimpleFileVisitor<>() {
      @Override
      public FileVisitResult visitFile(Path file, BasicFileAttributes attrs) throws IOException {
        Files.deleteIfExists(file);
        return FileVisitResult.CONTINUE;
      }

      @Override
      public FileVisitResult postVisitDirectory(Path dir, IOException error) throws IOException {
        if (error != null) {
          throw error;
        }
        Files.deleteIfExists(dir);
        return FileVisitResult.CONTINUE;
      }
    });
  }
}
