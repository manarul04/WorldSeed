# WorldSeed • Prototipe Godot

Buka project.godot melalui Godot 4.7.2, tunggu impor aset lalu tekan F5. Tidak perlu layanan daring. Dalam mode bawaan Awal kehidupan, tiga kelompok berisi 6, 7 dan 8 penyintas mulai tanpa rumah, pekerjaan, uang atau pemerintahan. Dunia tetap dalam satu era.

## Kamera dewa dan cahaya

- Tekan **V** atau pilih **Ke 2,5D** dan **Dari atas** untuk berganti pandangan di lokasi yang sama. Kedua kamera tetap bisa dipakai saat jeda. Tombol **Lahir** terpisah dan hanya diperlukan untuk bermain sebagai warga.
- Di 2,5D, tahan **Q** atau **E** untuk memutar, atau klik **Putar** untuk bergeser 45°. Geser dengan WASD, tombol panah atau seret kanan. Roda tetikus memperbesar ke arah penunjuk. Klik warga dengan **Amati** atau gunakan alat di tab lainnya seperti di peta.
- Tekan **L** atau klik **Cahaya** untuk memilih pagi, siang, senja atau malam. Klik **−** dan **+**, atau tekan **[** dan **]** untuk mengubah kekuatan efek per 10%. Pada 0%, efek cahaya tambahan dimatikan.
- Pilihan cahaya berlaku selama sesi bermain. Suasana ini tidak memajukan musim, memengaruhi panen atau mengubah isi simpanan.

## Menjelajah

- Putar roda tetikus untuk memperbesar. Seret dengan tombol kanan atau gunakan tombol panah untuk menggeser.
- Klik nama kerajaan untuk mendekat. Pilih Amati lalu klik warga untuk melihat usia, kesehatan, pekerjaan, uang dan keluarganya. Angka 0 berarti tidak ada relasi tercatat. Nomor di belakang nama adalah ID warga.
- Spasi menjeda atau kembali ke 1x. Empat musim membentuk satu tahun. Satu musim berlangsung tiga detik pada 1x.
- Wilayah menampilkan lingkaran pengaruh. Riwayat menampilkan 16 peristiwa terakhir. Esc menutup panel dan kembali ke Amati.
- Simpan menimpa satu slot lokal di user://island_v1.dat. Muat mengganti dunia aktif. Klik Baru lalu pilih Dunia kosong, Awal kehidupan, Desa berkembang, atau Dunia matang. Esc untuk batal. Simpan sebelum mengganti dunia.

## Lahir sebagai warga

Klik **Lahir** di atas peta. Permainan memilih keluarga siap punya anak, dengan prioritas wilayah yang kamu pilih. Bila belum ada pasangan yang siap, dua warga lajang dewasa yang memenuhi syarat bisa menikah. Di dunia kosong, tambahkan minimal dua warga dewasa di wilayah yang sama.

Kamu mewarisi ras dan ciri keluarga. Lingkaran emas menandai karaktermu. Seusai animasi kelahiran kamu bisa langsung berjalan sebagai anak kecil. Simulasi peta tetap berjalan saat kamera mengikuti karaktermu di ruang 3D.

- **WASD atau panah** untuk berjalan. Putar kamera dengan **Q / R** atau seret tombol kanan. Roda tetikus mengatur jarak.
- **E** untuk melambaikan tangan. Dekati warga terlebih dahulu untuk berteman.
- **F** untuk menebang pohon dekat tempat tinggal mulai usia 16 tahun. Bergerak membatalkan pekerjaan. Kayu menambah stok dan upah bergantung pada kas permukiman.
- **J** untuk mengganti profesi setelah berusia 16 tahun dan punya desa. Penghasilan dan produksi dihitung per musim. Pernikahan, kelahiran anak dan pemilihan raja mengikuti simulasi.
- **Spasi** untuk jeda. **1, 3, 8** mengatur laju waktu dunia. Gerak kendali dan sapaanmu tetap mengikuti waktu nyata.
- **Esc** untuk kembali ke mode dewa. Karaktermu melanjutkan kehidupan secara mandiri. Pilih **Kembali** untuk mengendalikannya lagi. Sesudah wafat kamu bisa lahir sebagai anak baru.
- Tombol **Simpan** memakai slot dunia yang sama. Setelah **Muat**, tekan **Kembali** untuk melanjutkan karakter yang masih hidup.

## Dari perkemahan ke pasar

Air, pangan, kayu dan batu dikumpulkan per musim. Api unggun muncul sebelum tenda pertama. Rumah, ladang dan sumur membuka pembagian kerja dan pemerintahan. Ketiga nama di layar menunjukkan lokasi kelompok, termasuk saat belum ada kerajaan. Di dunia kosong, tambahkan beberapa orang berdekatan lewat Warga.

Domba menyediakan wol dan petani menghasilkan serat kapas saat musim tanam. Penenun membuat kain, lalu penjahit menghasilkan pakaian. Setelah pasar berdiri warga dapat membeli baju dan perlengkapan. Klik Amati pada warga untuk melihat kualitas dan daya tahan pakaian. Klik nama desa untuk memeriksa stok serat, kain dan pakaian. Simpanan versi awal dimigrasikan saat dimuat.

## Air, hewan, dan ras

- Tab Benua: Tanah, Pasir, Laut, Danau, Sungai, dan Pohon. Laut untuk benua baru, Danau untuk cekungan di tengah daratan, Sungai untuk aliran tipis yang mengalir ke laut atau danau.
- Tab Makhluk memakai halaman: ras berakal (Manusia, Elf, Dwarf, Orc, Peri), herbivora dan omnivora darat (Domba, Rusa, Kelinci, Sapi, Babi hutan), lalu predator dan hewan air (Serigala, Beruang, Ikan, Katak, Buaya, Ubur-ubur). Hewan darat hanya bisa di-spawn di daratan; ikan, buaya, dan ubur-ubur hanya di air. Hewan tidak pernah muncul sendiri: mereka datang dari alat Makhluk atau lahir dari sepasang induk sejenis.
- Predator berburu mangsa yang sesuai habitatnya (serigala memburu kelinci, rusa, dan domba; buaya memburu katak dan ikan di pesisir; ubur-ubur memburu ikan). Pemburu desa juga dapat mengambil hewan darat saat pangan kota menipis.
- Ras memengaruhi kecepatan, kesehatan maksimum, kebutuhan pangan, umur, ukuran tubuh, dan penanda visual pada rig: Elf bertelinga lancip dan berumur panjang, Dwarf pendek berjenggot dan tahan lama, Orc besar bertaring dan cepat lapar, Peri kecil bersayap, cepat, dan sangat panjang umur. Anak mewarisi ras orang tuanya. Klik Amati pada warga atau satwa untuk melihat ras, diet, sifat, dan aktivitasnya.

## Eksperimen

- Pilih Warga, Tanah, Laut, atau Pohon lalu klik lokasi. Pusat desa dan bangunan terlindung dari perubahan garis pantai. Jalur dagang yang putus bisa menghilangkan muatan.
- Berkah meningkatkan panen. Meteor merusak warga, pohon dan bangunan di sekitar titik jatuh.
- Pajak mengganti tarif desa terdekat antara 40% dan 12%. Coba naikkan pajak saat persediaan pangan rendah. Kebahagiaan di bawah 20 dapat memicu pergantian pemimpin.
- Perang menurunkan relasi sehingga konflik mulai pada pembaruan musim. Aliansi mendamaikan pasangan kerajaan. Urutan sasaran Aruna ke Selat, Selat ke Rimba, Rimba ke Aruna.
- Amati kebutuhan kayu dan besi saat bangunan bertambah. Pedagang mengirim komoditas yang berlebih. Kapal tersedia setelah kedua desa punya enam bangunan. Stok bertambah ketika muatan tiba.

## Cakupan

Pertumbuhan, perdagangan dan konflik dihitung per musim. Aktivitas produksi dihitung dari profesi dan ketersediaan sumber daya desa, bukan pemindahan setiap barang oleh pekerja. Perang memakai perhitungan kekuatan, korban dan rampasan. Belum ada penaklukan wilayah atau pertempuran taktis. Desa bisa tumbuh hingga 20 bangunan. Karakter, hewan dan bangunan digambar dengan kode. Di mode warga, medan datar memakai perspektif 3D. Aset tegak menghadap kamera. Kamera menampilkan hingga 90 objek bergerak terdekat di area pandangnya. Semua warga tetap disimulasikan. Target saat ini desktop.

## Pengujian

Jalankan dari folder proyek setelah impor, dengan executable Godot tersedia sebagai godot.

- godot --headless --script verify.gd
- godot --script ui_check.gd
- godot --script life_check.gd
- godot --script rig_check.gd
- godot --headless --script test.gd untuk melihat statistik berkala

Mode rekaman dengan kamera otomatis memakai argumen pengguna -- preview. Permainan normal mulai di 1x dengan kendali kamera bebas.
