# Hasil Upgrade SLiMS 9.8.0 & Investigasi Error PHP 8.5

Laporan ini merangkum pelaksanaan pembaruan SLiMS Portable ke versi **9.8.0 (Bulian D Ace)** serta instalasi dan pengujian mendalam terhadap **PHP 8.5.10 (Thread Safe)** untuk mengungkap berbagai *error*, *incompatibility*, dan *deprecation* yang terjadi.

---

## 1. Status Pembaruan Sistem

| Komponen | Sebelum | Sesudah | Keterangan |
| :--- | :--- | :--- | :--- |
| **SLiMS Version** | `v9.7.2` (Bulian D Roger) | **`v9.8.0` (Bulian D Ace)** | Official patch diterapkan |
| **Database Index** | Index versi 9.7.2 | **Role 39 Index Applied** | Tabel `index_words` & `index_documents` dioptimasi |
| **PHP Version** | `8.3.23` (VS16 x64) | **`8.5.10` (VS17 x64)** | PHP 8.5 Thread Safe aktif |
| **Backup Tersedia** | - | `bulian_backup_v972` & `php83_backup` | Tersimpan di folder portable |

---

## 2. Temuan Error & Inkompatibilitas PHP 8.5 pada SLiMS

Sesuai tujuan pengujian, ditemukan beberapa tingkat error dan masalah kompatibilitas saat menjalankan SLiMS 9.8.0 di bawah PHP 8.5:

### A. Level Web Server (Fatal Crash / Access Violation)
* **Pesan Error di `httpd/logs/error.log`:**
  ```text
  [mpm_winnt:notice] AH00428: Parent: child process exited with status 3221225477 (0xC0000005) -- Restarting.
  ```
* **Penyebab:**
  1. `VCRUNTIME140.dll`: Portable SLiMS menyertakan runtime versi lama (14.20/VS2019), sedangkan PHP 8.5 di-link dengan toolset 14.44+ (VS2022).
  2. Biner Apache bawaan portable adalah **Apache 2.4.41 (VS16 tahun 2019)**. Ketika memuat modul `php8apache2_4.dll` milik PHP 8.5 (VS17 tahun 2026), terjadi *Segmentation Fault / Access Violation (`0xC0000005`)* pada *child worker process* saat menerima *request* HTTP.
* **Solusi/Workaround:** PHP 8.5 dapat berjalan via CLI atau PHP Built-in Server (`php -S`), namun modul in-process Apache 2.4.41 mengalami *crash*.

---

### B. Level Startup & Konfigurasi PHP INI
* **Pesan Deprecation saat PHP 8.5 dimuat:**
  ```text
  PHP Deprecated: PHP Startup: session.sid_length INI setting is deprecated in Unknown on line 0
  PHP Deprecated: PHP Startup: session.sid_bits_per_character INI setting is deprecated in Unknown on line 0
  ```
* **Penyebab:** Pada PHP 8.4 dan 8.5, pengaturan `session.sid_length` dan `session.sid_bits_per_character` pada `php.ini` telah dinyatakan usang (*deprecated*) karena PHP beralih ke format SID yang baku dan lebih aman secara kriptografis.
* **Ekstensi IMAP:** Ekstensi `imap` telah dihilangkan dari core PHP pada versi modern, sehingga `extension=imap` bawaan `php.ini` lama memunculkan peringatan kegagalan inisialisasi modul.

---

### C. Level Source Code SLiMS (Non-Canonical Cast Deprecations)
Di PHP 8.5, fitur *non-canonical typecasting* resmi di-deprecate dan memicu peringatan jika `display_errors = On` / `E_ALL`:
* **Pesan Deprecation:**
  ```text
  PHP Deprecated: Non-canonical cast (integer) is deprecated, use the (int) cast instead in admin/modules/system/index.php on line 305
  ```
* **Titik-titik Rawan di SLiMS & Library Pendukung:**
  Ditemukan puluhan penggunaan tipe casting lama seperti `(integer)` dan `(boolean)` di seluruh pustaka:
  * `admin/modules/system/index.php:305`: `(integer)$_POST['password_policy_min_length']`
  * `simbio2/simbio_GUI/paging/simbio_paging.inc.php:62`: `(integer)$_GET['page']`
  * `simbio2/simbio_DB/datagrid/simbio_dbgrid.inc.php:125`: `(integer)$_GET['page']`
  * `simbio2/simbio_FILE/simbio_file_upload.inc.php:141`: `(integer)$this->max_size`
  * `simbio2/simbio_UTILS/simbio_date.inc.php:243`: `(integer)$mix_year`
  * Komponen Zend Validator (`Ip.php`, `InArray.php`, `Identical.php`, `Barcode`): penggunaan `(boolean)` alih-alih `(bool)`.

---

### D. Level Exception Handling di `Extension.php`
* **Pesan Error:**
  ```text
  Fatal error: Uncaught Error: Call to undefined function SLiMS\__() in D:\pslims972-x64\amd64\httpd\htdocs\bulian\lib\Extension.php:133
  ```
* **Penyebab:** Ketika salah satu ekstensi PHP yang disyaratkan SLiMS tidak dimuat, `SLiMS\Extension::throwIfNotFulfilled()` dipanggil pada baris 179 [sysconfig.inc.php](file:///d:/pslims972-x64/amd64/httpd/htdocs/bulian/sysconfig.inc.php). Namun fungsi terjemahan `__()` baru didefinisikan pada baris selanjutnya, sehingga pemanggilan fungsi melempar Fatal Error alih-alih menampilkan pesan error ekstensi yang informatif.

---

## 3. Hasil Verifikasi Operasional SLiMS 9.8.0

Melalui pengujian CLI dan web server mandiri:
```text
System Environment
Information on SLiMS System Environment. Use this to support troubleshotting problem.

SLiMS Environment Mode................... Production
SLiMS Version............................ v9.8.0
Operating System......................... Windows 11 AMD64
PHP version.............................. 8.5.10
MySQL Database version................... 10.4.18-MariaDB-log
```

* **OPAC Homepage (`/index.php`):** Berhasil di-render lengkap dengan *slideshow*, *header*, dan modul pencarian.
* **Pencarian Koleksi:** Query bibliografi berhasil diproses dan disorot (*highlighted*).
* **Visitor Counter (`/index.php?p=visitor`):** Berfungsi normal dengan integrasi database.
* **Database Migration (Role 39):** Indeks `idx_word`, `idx_word_hits`, `idx_word_location`, dan `idx_document_id` telah terbentuk dan aktif di MariaDB.
