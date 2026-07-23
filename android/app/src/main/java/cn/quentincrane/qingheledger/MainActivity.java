package cn.quentincrane.qingheledger;

import android.app.Activity;
import android.content.Intent;
import android.content.ComponentName;
import android.content.SharedPreferences;
import android.content.pm.PackageManager;
import android.database.Cursor;
import android.net.Uri;
import android.provider.OpenableColumns;
import java.io.BufferedInputStream;
import java.io.ByteArrayInputStream;
import java.io.ByteArrayOutputStream;
import java.io.File;
import java.io.FileInputStream;
import java.io.FileOutputStream;
import java.io.InputStream;
import java.io.OutputStream;
import java.nio.ByteBuffer;
import java.nio.charset.CharacterCodingException;
import java.nio.charset.Charset;
import java.nio.charset.CodingErrorAction;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.zip.GZIPInputStream;
import java.util.zip.GZIPOutputStream;
import java.util.zip.ZipEntry;
import java.util.zip.ZipFile;
import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import io.flutter.plugin.common.MethodCall;
import io.flutter.plugin.common.MethodChannel;
import org.xmlpull.v1.XmlPullParser;
import org.xmlpull.v1.XmlPullParserFactory;

public class MainActivity extends FlutterActivity {
    private static final String CHANNEL = "qinghe/storage";
    private static final int EXPORT_REQUEST = 4101;
    private static final int IMPORT_BACKUP_REQUEST = 4102;
    private static final int IMPORT_STATEMENT_REQUEST = 4103;
    private static final int MAX_STATEMENT_ROWS = 50000;
    private static final long MAX_STATEMENT_BYTES = 25L * 1024L * 1024L;

    private MethodChannel.Result pendingResult;
    private String pendingExportData;
    private String pendingExportMimeType;
    private String pendingExportFileName;
    private boolean pendingExportCompressed;

    @Override
    public void configureFlutterEngine(FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);
        new MethodChannel(flutterEngine.getDartExecutor().getBinaryMessenger(), CHANNEL)
            .setMethodCallHandler(this::handleCall);
    }

    private void handleCall(MethodCall call, MethodChannel.Result result) {
        try {
            switch (call.method) {
                case "readData":
                    result.success(readPrivateFile());
                    break;
                case "writeData":
                    String data = call.argument("data");
                    writePrivateFile(data == null ? "{}" : data);
                    result.success(true);
                    break;
                case "exportBackup":
                    beginExport(
                        result,
                        call.argument("data"),
                        "application/octet-stream",
                        "qinghe-ledger-backup.qhb",
                        true
                    );
                    break;
                case "exportDocument":
                    beginExport(
                        result,
                        call.argument("data"),
                        call.argument("mimeType"),
                        call.argument("fileName"),
                        false
                    );
                    break;
                case "importBackup":
                    beginBackupImport(result);
                    break;
                case "importStatement":
                    beginStatementImport(result);
                    break;
                case "getLauncherIcon":
                    result.success(getLauncherIcon());
                    break;
                case "setLauncherIcon":
                    String iconId = call.argument("iconId");
                    setLauncherIcon(iconId == null ? "default" : iconId);
                    result.success(true);
                    break;
                default:
                    result.notImplemented();
            }
        } catch (Exception error) {
            result.error("STORAGE_ERROR", error.getMessage(), null);
        }
    }

    private void beginExport(
        MethodChannel.Result result,
        String data,
        String mimeType,
        String fileName,
        boolean compressed
    ) {
        if (pendingResult != null) {
            result.error("BUSY", "Another file operation is active", null);
            return;
        }
        pendingResult = result;
        pendingExportData = data;
        pendingExportMimeType = mimeType;
        pendingExportFileName = fileName;
        pendingExportCompressed = compressed;
        Intent document = new Intent(Intent.ACTION_CREATE_DOCUMENT);
        document.addCategory(Intent.CATEGORY_OPENABLE);
        document.setType(
            mimeType == null || mimeType.isEmpty() ? "text/plain" : mimeType
        );
        document.putExtra(
            Intent.EXTRA_TITLE,
            fileName == null || fileName.isEmpty() ? "qinghe-export.txt" : fileName
        );
        startActivityForResult(document, EXPORT_REQUEST);
    }

    private void beginBackupImport(MethodChannel.Result result) {
        if (pendingResult != null) {
            result.error("BUSY", "Another file operation is active", null);
            return;
        }
        pendingResult = result;
        Intent open = new Intent(Intent.ACTION_OPEN_DOCUMENT);
        open.addCategory(Intent.CATEGORY_OPENABLE);
        open.setType("*/*");
        open.putExtra(
            Intent.EXTRA_MIME_TYPES,
            new String[] {
                "application/json",
                "application/gzip",
                "application/octet-stream",
                "text/plain"
            }
        );
        startActivityForResult(open, IMPORT_BACKUP_REQUEST);
    }

    private void beginStatementImport(MethodChannel.Result result) {
        if (pendingResult != null) {
            result.error("BUSY", "Another file operation is active", null);
            return;
        }
        pendingResult = result;
        Intent open = new Intent(Intent.ACTION_OPEN_DOCUMENT);
        open.addCategory(Intent.CATEGORY_OPENABLE);
        open.setType("*/*");
        open.putExtra(
            Intent.EXTRA_MIME_TYPES,
            new String[] {
                "text/csv",
                "text/comma-separated-values",
                "text/plain",
                "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
                "application/vnd.ms-excel"
            }
        );
        startActivityForResult(open, IMPORT_STATEMENT_REQUEST);
    }


    private static final String[] LAUNCHER_ICON_IDS = new String[] {
        "default", "leaf", "wallet", "chart", "coins", "receipt", "minimal", "midnight"
    };

    private String launcherAliasClass(String iconId) {
        switch (iconId) {
            case "leaf": return getPackageName() + ".LauncherLeaf";
            case "wallet": return getPackageName() + ".LauncherWallet";
            case "chart": return getPackageName() + ".LauncherChart";
            case "coins": return getPackageName() + ".LauncherCoins";
            case "receipt": return getPackageName() + ".LauncherReceipt";
            case "minimal": return getPackageName() + ".LauncherMinimal";
            case "midnight": return getPackageName() + ".LauncherMidnight";
            default: return getPackageName() + ".LauncherDefault";
        }
    }

    private String getLauncherIcon() {
        SharedPreferences preferences = getSharedPreferences("qinghe_presentation", MODE_PRIVATE);
        return preferences.getString("launcher_icon", "default");
    }

    private void setLauncherIcon(String iconId) {
        boolean supported = false;
        for (String candidate : LAUNCHER_ICON_IDS) {
            if (candidate.equals(iconId)) {
                supported = true;
                break;
            }
        }
        if (!supported) iconId = "default";

        PackageManager manager = getPackageManager();
        for (String candidate : LAUNCHER_ICON_IDS) {
            ComponentName component = new ComponentName(this, launcherAliasClass(candidate));
            int state = candidate.equals(iconId)
                ? PackageManager.COMPONENT_ENABLED_STATE_ENABLED
                : PackageManager.COMPONENT_ENABLED_STATE_DISABLED;
            manager.setComponentEnabledSetting(
                component,
                state,
                PackageManager.DONT_KILL_APP
            );
        }
        getSharedPreferences("qinghe_presentation", MODE_PRIVATE)
            .edit()
            .putString("launcher_icon", iconId)
            .apply();
    }

    private File dataFile() {
        return new File(getFilesDir(), "qinghe_ledger.json");
    }

    private String readPrivateFile() throws Exception {
        File file = dataFile();
        if (!file.exists()) {
            File backup = new File(getFilesDir(), "qinghe_ledger.bak");
            File temporary = new File(getFilesDir(), "qinghe_ledger.tmp");
            if (backup.exists()) {
                backup.renameTo(file);
            } else if (temporary.exists()) {
                temporary.renameTo(file);
            }
        }
        if (!file.exists()) return "";
        try (InputStream input = new FileInputStream(file)) {
            return readAllText(input, StandardCharsets.UTF_8);
        }
    }

    private void writePrivateFile(String data) throws Exception {
        File directory = getFilesDir();
        File target = dataFile();
        File temporary = new File(directory, "qinghe_ledger.tmp");
        File backup = new File(directory, "qinghe_ledger.bak");

        try (FileOutputStream output = new FileOutputStream(temporary)) {
            output.write(data.getBytes(StandardCharsets.UTF_8));
            output.flush();
            output.getFD().sync();
        }

        if (backup.exists() && !backup.delete()) {
            throw new IllegalStateException("Unable to clear old backup file");
        }
        if (target.exists() && !target.renameTo(backup)) {
            throw new IllegalStateException("Unable to stage existing data file");
        }
        if (!temporary.renameTo(target)) {
            if (backup.exists()) backup.renameTo(target);
            throw new IllegalStateException("Unable to commit data file");
        }
        if (backup.exists()) backup.delete();
        QingheSummaryWidget.updateAll(this);
    }

    private byte[] readAllBytes(InputStream input) throws Exception {
        return readAllBytes(input, Long.MAX_VALUE);
    }

    private byte[] readAllBytes(InputStream input, long limit) throws Exception {
        ByteArrayOutputStream output = new ByteArrayOutputStream();
        byte[] buffer = new byte[8192];
        int count;
        long total = 0;
        while ((count = input.read(buffer)) != -1) {
            total += count;
            if (total > limit) {
                throw new IllegalArgumentException("Statement file exceeds 25 MB limit");
            }
            output.write(buffer, 0, count);
        }
        return output.toByteArray();
    }

    private String readAllText(InputStream input, Charset charset) throws Exception {
        return new String(readAllBytes(input), charset);
    }

    @Override
    protected void onActivityResult(int requestCode, int resultCode, Intent data) {
        super.onActivityResult(requestCode, resultCode, data);
        if (pendingResult == null) return;
        if (resultCode != Activity.RESULT_OK || data == null || data.getData() == null) {
            pendingResult.success(null);
            clearPending();
            return;
        }
        Uri uri = data.getData();
        try {
            if (requestCode == EXPORT_REQUEST) {
                try (OutputStream output = getContentResolver().openOutputStream(uri)) {
                    if (output == null) throw new IllegalStateException("Cannot open output file");
                    byte[] payload = (pendingExportData == null ? "{}" : pendingExportData)
                        .getBytes(StandardCharsets.UTF_8);
                    output.write(pendingExportCompressed ? gzip(payload) : payload);
                }
                pendingResult.success(uri.toString());
            } else if (requestCode == IMPORT_BACKUP_REQUEST) {
                try (InputStream input = getContentResolver().openInputStream(uri)) {
                    if (input == null) throw new IllegalStateException("Cannot open input file");
                    pendingResult.success(decodeBackup(readAllBytes(input)));
                }
            } else if (requestCode == IMPORT_STATEMENT_REQUEST) {
                pendingResult.success(parseStatement(uri));
            }
        } catch (Exception error) {
            pendingResult.error("FILE_ERROR", error.getMessage(), null);
        }
        clearPending();
    }

    private byte[] gzip(byte[] input) throws Exception {
        ByteArrayOutputStream output = new ByteArrayOutputStream();
        try (GZIPOutputStream gzip = new GZIPOutputStream(output)) {
            gzip.write(input);
        }
        return output.toByteArray();
    }

    private String decodeBackup(byte[] bytes) throws Exception {
        if (bytes.length >= 2 &&
            (bytes[0] & 0xFF) == 0x1F &&
            (bytes[1] & 0xFF) == 0x8B) {
            try (GZIPInputStream input = new GZIPInputStream(new ByteArrayInputStream(bytes))) {
                return readAllText(input, StandardCharsets.UTF_8);
            }
        }
        return new String(bytes, StandardCharsets.UTF_8);
    }

    private Map<String, Object> parseStatement(Uri uri) throws Exception {
        String fileName = queryDisplayName(uri);
        String mimeType = getContentResolver().getType(uri);
        if (mimeType == null) mimeType = "application/octet-stream";
        long declaredSize = queryFileSize(uri);
        if (declaredSize > MAX_STATEMENT_BYTES) {
            throw new IllegalArgumentException("Statement file exceeds 25 MB limit");
        }
        boolean xlsx = fileName.toLowerCase().endsWith(".xlsx") ||
            mimeType.contains("spreadsheetml");

        List<List<String>> rows;
        if (xlsx) {
            rows = parseXlsx(uri);
        } else {
            byte[] bytes;
            try (InputStream input = getContentResolver().openInputStream(uri)) {
                if (input == null) throw new IllegalStateException("Cannot open statement file");
                bytes = readAllBytes(input, MAX_STATEMENT_BYTES);
            }
            if (bytes.length >= 4 && bytes[0] == 'P' && bytes[1] == 'K') {
                rows = parseXlsxBytes(bytes);
                mimeType = "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet";
            } else {
                rows = parseCsv(decodeStatementText(bytes));
            }
        }

        if (rows.size() > MAX_STATEMENT_ROWS) {
            throw new IllegalArgumentException("Statement contains too many rows");
        }
        Map<String, Object> result = new HashMap<>();
        result.put("fileName", fileName);
        result.put("mimeType", mimeType);
        result.put("rows", rows);
        return result;
    }

    private String queryDisplayName(Uri uri) {
        try (Cursor cursor = getContentResolver().query(
            uri,
            new String[] { OpenableColumns.DISPLAY_NAME },
            null,
            null,
            null
        )) {
            if (cursor != null && cursor.moveToFirst()) {
                int index = cursor.getColumnIndex(OpenableColumns.DISPLAY_NAME);
                if (index >= 0) return cursor.getString(index);
            }
        } catch (Exception ignored) {
        }
        String last = uri.getLastPathSegment();
        return last == null || last.isEmpty() ? "statement" : last;
    }

    private long queryFileSize(Uri uri) {
        try (Cursor cursor = getContentResolver().query(
            uri,
            new String[] { OpenableColumns.SIZE },
            null,
            null,
            null
        )) {
            if (cursor != null && cursor.moveToFirst()) {
                int index = cursor.getColumnIndex(OpenableColumns.SIZE);
                if (index >= 0 && !cursor.isNull(index)) return cursor.getLong(index);
            }
        } catch (Exception ignored) {
        }
        return -1L;
    }

    private String decodeStatementText(byte[] bytes) throws Exception {
        int offset = 0;
        if (bytes.length >= 3 &&
            (bytes[0] & 0xFF) == 0xEF &&
            (bytes[1] & 0xFF) == 0xBB &&
            (bytes[2] & 0xFF) == 0xBF) {
            offset = 3;
        }
        ByteBuffer buffer = ByteBuffer.wrap(bytes, offset, bytes.length - offset);
        try {
            return StandardCharsets.UTF_8.newDecoder()
                .onMalformedInput(CodingErrorAction.REPORT)
                .onUnmappableCharacter(CodingErrorAction.REPORT)
                .decode(buffer)
                .toString();
        } catch (CharacterCodingException ignored) {
            return new String(bytes, offset, bytes.length - offset, Charset.forName("GB18030"));
        }
    }

    private List<List<String>> parseCsv(String text) {
        List<List<String>> rows = new ArrayList<>();
        List<String> row = new ArrayList<>();
        StringBuilder cell = new StringBuilder();
        boolean quoted = false;
        for (int i = 0; i < text.length(); i++) {
            char ch = text.charAt(i);
            if (quoted) {
                if (ch == '"') {
                    if (i + 1 < text.length() && text.charAt(i + 1) == '"') {
                        cell.append('"');
                        i++;
                    } else {
                        quoted = false;
                    }
                } else {
                    cell.append(ch);
                }
                continue;
            }
            if (ch == '"') {
                quoted = true;
            } else if (ch == ',') {
                row.add(cell.toString());
                cell.setLength(0);
            } else if (ch == '\n' || ch == '\r') {
                if (ch == '\r' && i + 1 < text.length() && text.charAt(i + 1) == '\n') i++;
                row.add(cell.toString());
                cell.setLength(0);
                rows.add(row);
                if (rows.size() > MAX_STATEMENT_ROWS) break;
                row = new ArrayList<>();
            } else {
                cell.append(ch);
            }
        }
        if (cell.length() > 0 || !row.isEmpty()) {
            row.add(cell.toString());
            rows.add(row);
        }
        return rows;
    }

    private List<List<String>> parseXlsx(Uri uri) throws Exception {
        File temporary = new File(getCacheDir(), "qinghe-statement-import.xlsx");
        try (InputStream input = getContentResolver().openInputStream(uri);
             OutputStream output = new FileOutputStream(temporary)) {
            if (input == null) throw new IllegalStateException("Cannot open XLSX file");
            byte[] buffer = new byte[8192];
            int count;
            long total = 0;
            while ((count = input.read(buffer)) != -1) {
                total += count;
                if (total > MAX_STATEMENT_BYTES) {
                    throw new IllegalArgumentException("Statement file exceeds 25 MB limit");
                }
                output.write(buffer, 0, count);
            }
        }
        try {
            return parseXlsxFile(temporary);
        } finally {
            temporary.delete();
        }
    }

    private List<List<String>> parseXlsxBytes(byte[] bytes) throws Exception {
        File temporary = new File(getCacheDir(), "qinghe-statement-import-bytes.xlsx");
        try (OutputStream output = new FileOutputStream(temporary)) {
            output.write(bytes);
        }
        try {
            return parseXlsxFile(temporary);
        } finally {
            temporary.delete();
        }
    }

    private List<List<String>> parseXlsxFile(File file) throws Exception {
        try (ZipFile zip = new ZipFile(file)) {
            List<String> sharedStrings = readSharedStrings(zip);
            String worksheetPath = resolveFirstWorksheetPath(zip);
            ZipEntry worksheet = zip.getEntry(worksheetPath);
            if (worksheet == null) worksheet = zip.getEntry("xl/worksheets/sheet1.xml");
            if (worksheet == null) throw new IllegalArgumentException("XLSX contains no worksheet");
            try (InputStream input = new BufferedInputStream(zip.getInputStream(worksheet))) {
                return readWorksheet(input, sharedStrings);
            }
        }
    }

    private List<String> readSharedStrings(ZipFile zip) throws Exception {
        List<String> values = new ArrayList<>();
        ZipEntry entry = zip.getEntry("xl/sharedStrings.xml");
        if (entry == null) return values;
        XmlPullParser parser = newParser(zip.getInputStream(entry));
        StringBuilder current = null;
        int event;
        while ((event = parser.next()) != XmlPullParser.END_DOCUMENT) {
            if (event == XmlPullParser.START_TAG && "si".equals(parser.getName())) {
                current = new StringBuilder();
            } else if (event == XmlPullParser.START_TAG && "t".equals(parser.getName()) && current != null) {
                current.append(parser.nextText());
            } else if (event == XmlPullParser.END_TAG && "si".equals(parser.getName()) && current != null) {
                values.add(current.toString());
                current = null;
            }
        }
        return values;
    }

    private String resolveFirstWorksheetPath(ZipFile zip) throws Exception {
        ZipEntry workbook = zip.getEntry("xl/workbook.xml");
        ZipEntry relationships = zip.getEntry("xl/_rels/workbook.xml.rels");
        if (workbook == null || relationships == null) return "xl/worksheets/sheet1.xml";

        String relationshipId = null;
        XmlPullParser workbookParser = newParser(zip.getInputStream(workbook));
        int event;
        while ((event = workbookParser.next()) != XmlPullParser.END_DOCUMENT) {
            if (event == XmlPullParser.START_TAG && "sheet".equals(workbookParser.getName())) {
                relationshipId = workbookParser.getAttributeValue(
                    "http://schemas.openxmlformats.org/officeDocument/2006/relationships",
                    "id"
                );
                if (relationshipId == null) relationshipId = workbookParser.getAttributeValue(null, "r:id");
                break;
            }
        }
        if (relationshipId == null) return "xl/worksheets/sheet1.xml";

        XmlPullParser relParser = newParser(zip.getInputStream(relationships));
        while ((event = relParser.next()) != XmlPullParser.END_DOCUMENT) {
            if (event == XmlPullParser.START_TAG && "Relationship".equals(relParser.getName())) {
                String id = relParser.getAttributeValue(null, "Id");
                if (relationshipId.equals(id)) {
                    String target = relParser.getAttributeValue(null, "Target");
                    if (target == null) break;
                    while (target.startsWith("../")) target = target.substring(3);
                    if (target.startsWith("/")) target = target.substring(1);
                    return target.startsWith("xl/") ? target : "xl/" + target;
                }
            }
        }
        return "xl/worksheets/sheet1.xml";
    }

    private List<List<String>> readWorksheet(
        InputStream input,
        List<String> sharedStrings
    ) throws Exception {
        List<List<String>> rows = new ArrayList<>();
        XmlPullParser parser = newParser(input);
        List<String> currentRow = null;
        String cellReference = null;
        String cellType = null;
        String cellValue = "";
        String inlineText = "";
        int event;
        while ((event = parser.next()) != XmlPullParser.END_DOCUMENT) {
            String name = parser.getName();
            if (event == XmlPullParser.START_TAG) {
                if ("row".equals(name)) {
                    currentRow = new ArrayList<>();
                } else if ("c".equals(name)) {
                    cellReference = parser.getAttributeValue(null, "r");
                    cellType = parser.getAttributeValue(null, "t");
                    cellValue = "";
                    inlineText = "";
                } else if ("v".equals(name)) {
                    cellValue = parser.nextText();
                } else if ("t".equals(name) && "inlineStr".equals(cellType)) {
                    inlineText += parser.nextText();
                }
            } else if (event == XmlPullParser.END_TAG) {
                if ("c".equals(name) && currentRow != null) {
                    int column = columnIndex(cellReference);
                    while (currentRow.size() <= column) currentRow.add("");
                    String value = "inlineStr".equals(cellType) ? inlineText : cellValue;
                    if ("s".equals(cellType)) {
                        try {
                            int index = Integer.parseInt(cellValue);
                            value = index >= 0 && index < sharedStrings.size()
                                ? sharedStrings.get(index)
                                : cellValue;
                        } catch (NumberFormatException ignored) {
                        }
                    } else if ("b".equals(cellType)) {
                        value = "1".equals(cellValue) ? "TRUE" : "FALSE";
                    }
                    currentRow.set(column, value == null ? "" : value);
                } else if ("row".equals(name) && currentRow != null) {
                    rows.add(currentRow);
                    if (rows.size() > MAX_STATEMENT_ROWS) break;
                    currentRow = null;
                }
            }
        }
        return rows;
    }

    private XmlPullParser newParser(InputStream input) throws Exception {
        XmlPullParserFactory factory = XmlPullParserFactory.newInstance();
        factory.setNamespaceAware(true);
        XmlPullParser parser = factory.newPullParser();
        parser.setInput(input, "UTF-8");
        return parser;
    }

    private int columnIndex(String reference) {
        if (reference == null || reference.isEmpty()) return 0;
        int result = 0;
        for (int i = 0; i < reference.length(); i++) {
            char ch = reference.charAt(i);
            if (ch < 'A' || ch > 'Z') break;
            result = result * 26 + (ch - 'A' + 1);
        }
        return Math.max(0, result - 1);
    }

    private void clearPending() {
        pendingResult = null;
        pendingExportData = null;
        pendingExportMimeType = null;
        pendingExportFileName = null;
        pendingExportCompressed = false;
    }
}
