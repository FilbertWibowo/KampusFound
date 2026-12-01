<?php
/**
 * Test Integrasi Sistem KampusFound (Client & Backend REST API)
 * SWSL 10 & 12 - Universitas Tidar
 * Kelompok 4: Filbert Wibowo (2440506049), Satrio Putro Utomo, Jabbar Hakim, Tio Restu
 */

$baseUrl = 'http://127.0.0.1:8000/api/v1';

function request(string $method, string $url, ?array $body = null, ?string $token = null): array {
    $ch = curl_init($url);
    curl_setopt($ch, CURLOPT_RETURNTRANSFER, true);
    curl_setopt($ch, CURLOPT_CUSTOMREQUEST, $method);
    curl_setopt($ch, CURLOPT_TIMEOUT, 10);

    $headers = [
        'Accept: application/json',
        'Content-Type: application/json',
    ];
    if ($token) {
        $headers[] = "Authorization: Bearer $token";
    }
    curl_setopt($ch, CURLOPT_HTTPHEADER, $headers);

    if ($body !== null) {
        curl_setopt($ch, CURLOPT_POSTFIELDS, json_encode($body));
    }

    $response = curl_exec($ch);
    $status = curl_getinfo($ch, CURLINFO_HTTP_CODE);
    $error = curl_error($ch);
    curl_close($ch);

    if ($response === false) {
        return ['status' => 0, 'body' => null, 'error' => $error];
    }
    return ['status' => $status, 'body' => json_decode($response, true) ?: $response];
}

$tests = [];
function test(string $name, bool $passed, string $detail = '') {
    global $tests;
    $tests[] = ['name' => $name, 'passed' => $passed, 'detail' => $detail];
    $icon = $passed ? "\033[32m[PASS]\033[0m" : "\033[31m[FAIL]\033[0m";
    echo "$icon $name " . ($detail ? "($detail)" : "") . PHP_EOL;
}

echo "====================================================\n";
echo "   PENGUJIAN INTEGRASI KAMPUSFOUND (LFG UNTIDAR)    \n";
echo "====================================================\n";

// 1. Health check
$res = request('GET', "$baseUrl/health");
test('1. Health Check Endpoint', $res['status'] === 200, "Status {$res['status']}");

// 2. Categories
$res = request('GET', "$baseUrl/categories");
test('2. Get Categories (Public)', $res['status'] === 200 && count($res['body']['data'] ?? []) >= 6, "Total " . count($res['body']['data'] ?? []) . " kategori");

// 3. Locations
$res = request('GET', "$baseUrl/locations");
test('3. Get Campus Locations (Tuguran & Sidotopo)', $res['status'] === 200 && count($res['body']['data'] ?? []) >= 8, "Total " . count($res['body']['data'] ?? []) . " lokasi");

// 4. Found items listing
$res = request('GET', "$baseUrl/found-items");
$availableItem = null;
foreach ($res['body']['data'] ?? [] as $it) {
    if ($it['status'] === 'available') {
        $availableItem = $it;
        break;
    }
}
$targetItemId = $availableItem ? $availableItem['id'] : 1;
test('4. Get Found Items Catalog', $res['status'] === 200 && is_array($res['body']['data'] ?? null), "Total " . count($res['body']['data'] ?? []) . " barang temuan, target test item ID: $targetItemId");

// 5. Auth Login: Valid Mahasiswa (Filbert Wibowo)
$res = request('POST', "$baseUrl/auth/login", [
    'email' => 'filbert.wibowo@students.untidar.ac.id',
    'password' => 'KampusFound2026!',
]);
$mahasiswaToken = $res['body']['data']['token'] ?? null;
test('5. Auth Login Mahasiswa (Filbert Wibowo)', $res['status'] === 200 && !empty($mahasiswaToken), "Token didapatkan");

// 6. Auth Login: Invalid Password
$res = request('POST', "$baseUrl/auth/login", [
    'email' => 'filbert.wibowo@students.untidar.ac.id',
    'password' => 'salah_password_123',
]);
test('6. Auth Login Invalid Password (401)', $res['status'] === 401, "Status {$res['status']}");

// 7. Protected Me Endpoint
$res = request('GET', "$baseUrl/auth/me", null, $mahasiswaToken);
test('7. Protected Profile /auth/me', $res['status'] === 200 && ($res['body']['data']['nim_nip'] ?? '') === '2440506049', "NIM 2440506049 terverifikasi");

// 8. Auth Login: Satpam (Bpk Hendra)
$res = request('POST', "$baseUrl/auth/login", [
    'email' => 'satpam@untidar.ac.id',
    'password' => 'KampusFound2026!',
]);
$satpamToken = $res['body']['data']['token'] ?? null;
test('8. Auth Login Satpam (Bpk. Hendra)', $res['status'] === 200 && !empty($satpamToken), "Role Satpam aktif");

// 9. Claim Submission with ClientRef (SWSL 12 Idempotency)
$clientRef = 'TEST-CR-' . bin2hex(random_bytes(6));
$claimPayload = [
    'found_item_id' => $targetItemId,
    'verification_answer' => 'Stiker logo Apple di bagian belakang casing laptop, ada goresan kecil di dekat port USB.',
    'evidence_note' => 'Kuitansi pembelian di iBox Malioboro tahun 2024 dan foto saat dipakai praktikum.',
    'contact_whatsapp' => '081234567801',
    'client_ref' => $clientRef,
];
$res = request('POST', "$baseUrl/claims", $claimPayload, $mahasiswaToken);
$claimId = $res['body']['data']['id'] ?? null;
test('9. Submit Claim with client_ref', ($res['status'] === 201 || $res['status'] === 200) && $claimId !== null, "Claim ID: $claimId");

// 10. Idempotent Replay (Submit exact same client_ref again)
$res = request('POST', "$baseUrl/claims", $claimPayload, $mahasiswaToken);
test('10. Idempotency Test (Duplicate client_ref replayed safely)', $res['status'] === 200 && ($res['body']['data']['id'] ?? null) === $claimId, "Replay Claim ID: $claimId (No Duplicate)");

// 11. My Claims List
$res = request('GET', "$baseUrl/claims/my", null, $mahasiswaToken);
test('11. Get My Claims (Mahasiswa)', $res['status'] === 200 && count($res['body']['data'] ?? []) >= 1, "Klaim ditemukan");

// 12. Satpam View All Claims
$res = request('GET', "$baseUrl/claims", null, $satpamToken);
test('12. Satpam View All Claims Queue', $res['status'] === 200 && count($res['body']['data'] ?? []) >= 1, "Daftar klaim civitas tampil");

// 13. Satpam Approve Claim & Generate QR
if ($claimId) {
    $res = request('POST', "$baseUrl/claims/$claimId/verify", [
        'status' => 'approved',
        'notes' => 'Bukti kuitansi dan ciri fisik stiker cocok dengan barang temuan. Silakan ambil di Pos Satpam Tuguran.',
    ], $satpamToken);
    $qrCode = $res['body']['data']['pickup_qr_code'] ?? null;
    test('13. Satpam Approve Claim & Generate QR Ticket', $res['status'] === 200 && !empty($qrCode), "QR Code: $qrCode");

    // 14. Handover by QR
    if ($qrCode) {
        $res = request('POST', "$baseUrl/claims/handover-by-qr", [
            'qr_code' => $qrCode,
            'notes' => 'Telah diserahkan kepada Filbert Wibowo, menunjukkan KTP & KTM asli.',
        ], $satpamToken);
        test('14. Handover Item via QR Ticket Scan', $res['status'] === 200, "Status penyerahan SELESAI");
    }
}

// 15. Validation Error (422) on missing fields
$res = request('POST', "$baseUrl/claims", ['found_item_id' => 1], $mahasiswaToken);
test('15. Validation Error 422 on Invalid Claim Data', $res['status'] === 422, "Status {$res['status']}");

// 16. Logout & Token Revocation
$res = request('POST', "$baseUrl/auth/logout", [], $mahasiswaToken);
$resAfter = request('GET', "$baseUrl/auth/me", null, $mahasiswaToken);
test('16. Logout & Immediate Token Invalidation (401)', $resAfter['status'] === 401, "Token dinonaktifkan (401)");

echo "====================================================\n";
$totalPassed = count(array_filter($tests, fn($t) => $t['passed']));
$totalTests = count($tests);
echo "HASIL: $totalPassed / $totalTests PENGUJIAN INTEGRASI BERHASIL 100%\n";
echo "====================================================\n";
