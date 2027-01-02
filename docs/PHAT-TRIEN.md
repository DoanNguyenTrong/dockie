# Ghi chú phát triển

Dành cho ai muốn sửa mã hoặc tự dựng app. Cần Xcode hoặc Command Line Tools 26 trở lên, Git và Rust ổn định có Cargo (hỗ trợ Rust 2024).

- `./build.sh` tạo `build/Dockie.app` trong dự án. Chạy `open build/Dockie.app` từ thư mục gốc để mở app.
- `./build.sh install` dựng rồi cài vào `/Applications/Dockie.app`.
- Cấu hình nằm ở `~/Library/Application Support/Dockie/config.json`.
- Nếu Dock macOS không trở lại, chạy `"/Applications/Dockie.app/Contents/MacOS/Dockie" --restore-dock`.

Biến môi trường khi thử: `BEN_HOME` (cấu hình riêng), `BEN_DOCK_DOMAIN` (Dock giả), `BEN_HOUR` (giờ giả), `BEN_OPEN` (mở bảng), `BEN_SELFTEST=1`, `BEN_T` (mốc thời gian của cảnh), `BEN_AWAKE=1` (không cho cảnh nghỉ).

Khi đang sửa, dùng `FAST="-Onone -j8" ./build.sh` để dựng nhanh vào cùng đường dẫn `build/Dockie.app`. Không cài và không đo tốc độ bằng bản này.

## Kiểm tra Dockie

`tools/tinyasr.sh` lấy mã nguồn và hai bộ mô hình từ một commit cố định của TinyASR. Bộ nhớ đệm nằm trong `build/tinyasr`. Gói ứng dụng chứa thư viện liên kết tĩnh, các mô hình và thông tin giấy phép trong `Contents/Resources/TinyASR`. Cần mạng ở lần dựng đầu. Khi chạy, chỉ nhánh Apple Speech có thao tác tải ngôn ngữ theo yêu cầu.

`Sources/Language.swift` quản lý ngôn ngữ giao diện. Đặt chuỗi trong `tr("Tiếng Việt", "English")` ở lúc hiển thị để tránh giữ bản dịch cũ trong bộ nhớ đệm. macOS chọn ngôn ngữ hộp thoại cấp quyền theo hệ thống từ `Assets/*.lproj`.

**Chung** đứng đầu thanh bên trong Cài đặt, gồm ngôn ngữ, cách hoạt động của dock, mở cùng máy và cập nhật. Nhóm **Giao diện** có hai trang **Dock** và **Trình chuyển ứng dụng**. Mỗi trang có công tắc riêng cùng tuỳ chọn chủ đề, cỡ biểu tượng, mức phóng to, tên ứng dụng và con thuyền ở cảnh Bến sông. Trang **Trình chuyển ứng dụng** còn có công tắc riêng cho số thông báo.

`Config.switcher` lưu giao diện bảng ⌘Tab. Khi đọc cấu hình cũ lần đầu, `Store` lấy chủ đề, tuỳ chọn con thuyền và mức phóng to từ dock theo giới hạn của bảng cũ. Từ đó hai trang lưu độc lập. Chạy `Tests/run.sh Tests/AppearanceTests.swift` để kiểm tra chuyển đổi cấu hình.

`Sources/QuickAccess.swift` giữ các biểu tượng trên một hàng theo vị trí bấm của macOS. Cỡ 56–128 pt là giới hạn cho biểu tượng đang chọn. Khi bật phóng to, các biểu tượng còn lại nhỏ hơn. Nếu hiện tên, chỉ tên ứng dụng đang chọn nằm dưới biểu tượng đó. `Sources/SwitcherScene.swift` vẽ cảnh động riêng kể cả khi dock tắt và tuân theo tuỳ chọn **Giảm chuyển động** của macOS.

Dockie dùng quyền Trợ năng để đọc tên ứng dụng, vị trí các nút và lựa chọn hiện tại, không cần quyền Ghi màn hình. Nếu thiếu quyền hoặc không khớp được đầy đủ các ứng dụng, Dockie giữ nguyên bảng mặc định. macOS vẫn sắp xếp ứng dụng, xử lý phím tắt và nhận các cú bấm chuột.

Dockie xuất hiện trong bảng ⌘Tab khi cửa sổ Cài đặt hoặc màn hình chào còn mở, kể cả khi tắt **Trình chuyển ứng dụng**. Khi tắt dock, Dockie trả lại Dock macOS và khôi phục kích thước những cửa sổ đã chỉnh. Chạy `Tests/QuickAccess.sh` để kiểm tra hoặc `Tests/QuickAccess.sh --render` để lưu ảnh toàn bộ bảng ⌘Tab của từng giao diện vào `build/app-switcher/`.

Chọn **Mô hình** và **Ngôn ngữ** ngay trong bảng ghi âm. Bảng này và Cài đặt dùng chung `SpeechPickers`. Khi bật **Tự chép lời**, `LiveAudio` đồng bộ tiếng micro và tiếng máy theo mốc thời gian rồi chuyển thành âm thanh mono 16 kHz. `LiveTranscript` cập nhật bản nháp ngay khi đang ghi, kể cả khi đóng bảng. Khi bật **Lưu âm thanh**, Dockie xử lý toàn bộ bản ghi sau khi dừng để lưu văn bản. Người dùng vẫn có thể sao chép bản nháp trong lúc chờ. Bấm biểu tượng bong bóng thoại cạnh bản ghi để xem hoặc ẩn bản chép lời. Nút **Sao chép** lấy toàn bộ văn bản. Chạy `Tests/run.sh Tests/VoicePanelTests.swift --render` để xem bản tiếng Việt và tiếng Anh trong `build/voice-panel/`.

`LanguageDetection` dùng TinyLID và Silero VAD để xác định ngôn ngữ một lần cho mỗi bản ghi. `SpeechInput` chuyển phần âm thanh đầu tiên cho mô hình đã chọn rồi tiếp tục đọc dữ liệu trực tiếp. Khi lưu, Dockie ghi mã ngôn ngữ vào thuộc tính mở rộng của tệp văn bản. Chế độ tự nhận diện dùng tệp riêng để giữ nguyên kết quả chép lời khi chọn ngôn ngữ thủ công.

Khi chỉ cần văn bản, `SoundRecorder` nhận `nil` thay cho URL và không tạo `AVAssetWriter`. Nút **Bỏ âm thanh** huỷ tệp đang ghi nhưng vẫn cho bộ nhận dạng xử lý phần cuối. Văn bản tạm nằm trong bộ nhớ cho tới khi xoá, bắt đầu lần mới hoặc thoát.

Xem lệnh chạy kiểm tra trong [hướng dẫn](GETTING-STARTED.md#verification).

## Chụp, quay, ghi âm

⌃⌥S chụp một vùng, ⌃⌥R quay hoặc dừng quay, ⌃⌥M ghi âm hoặc dừng. Ảnh và phim nằm ở `~/Pictures/Dockie`, bản ghi âm ở `~/Music/Dockie`.

## Thú nuôi

Hình lấy từ [Fluent Emoji](https://github.com/microsoft/fluentui-emoji) của Microsoft (giấy phép MIT, bản gốc và giấy phép ở `Assets/fluent`). `tools/pets.py` tách từng hình thành đầu, thân, đuôi, chân và đổi màu lông, kết quả ở `Assets/pets`. Capybara và đuôi cáo vẽ thêm theo cùng nét. Khớp và tư thế ở `Sources/Critter.swift`, tính nết và bảng chăm sóc ở `Sources/Pets.swift`. Nuôi được tối đa ba con, ẩn hiện bằng menu chuột phải hoặc trong Cài đặt.

Trò chơi ở `Sources/Play.swift`: thêm một trò thì thêm vào `PlayKind`, cho đồ chơi chạy trong `stepGame`, cho thú phản ứng trong `act`, vẽ trong `ToyLayer`. Thú luôn đi trên mép dock (`Pets.ground`), giới hạn theo dock lúc không phóng to. `PetActor` là đối tượng dùng chung nên lớp vẽ phải nhận số khung hình (`PetSprite.frame`), nếu không SwiftUI bỏ qua và hình đứng khựng. `Pets.busy` giữ dock hiện tới khi chơi, ăn, vuốt ve xong; bấm sang cửa sổ khác thì `DockController.clickedAway` thôi giữ.

## Bài đang phát

Tiện ích **Trình phát** giữ mã `music` trong cấu hình. `MediaSources.active()` đọc tiến trình có đầu ra âm thanh từ CoreAudio, rồi tìm ứng dụng chủ theo PID, vị trí tệp thực thi và mã ứng dụng. `MediaSelection` trong `Music.swift` đợi hai lần kiểm tra liên tiếp trước khi tự đổi nguồn. Người dùng có thể chọn một ứng dụng cụ thể trong `MusicPanel`. `MusicTileLayout` tính cả vị trí vẽ và vùng bấm theo cỡ tiện ích.

`Player.swift` lọc địa chỉ thẻ theo `sites`. Trình phát Apple Music, Spotify, VLC và QuickTime nhận lệnh trực tiếp qua AppleScript. Các ứng dụng khác dùng phím điều khiển chung của macOS. Dockie chỉ lấy tên cửa sổ cho Firefox, Zen và các ứng dụng thuộc nhóm nhạc hoặc video. Đặt `BEN_MEDIA=nghe` để thử phát hiện âm thanh thật khi dùng `BEN_MOUSE`.

## Menu của từng app

`Sources/AppMenu.swift` đọc thanh menu của app qua quyền Trợ năng, menu con chỉ đọc khi mở tới (`LazyMenu`), bấm bằng `AXPress` sau khi đưa app lên trước. `BEN_LOG=menu` in menu của mọi app đang chạy, không in tên cửa sổ.

## Cửa sổ nằm giữa cảnh và thú

`Room.gap(.behind)` cho cửa sổ dừng cao hơn mép dock 12 điểm (ở cỡ biểu tượng 32, tỉ lệ theo cỡ), để mép dưới khuất sau phần chân cảnh. Cảnh và thú vẫn vẽ trên cửa sổ như các chế độ khác.

## Lửa, nước và khói

`Sources/Breath.swift`: `Puff` tính sẵn ảnh cụm khói và cụm lửa, `Pen.stream` thả hạt. `Breath.at` bốc thăm mỗi lượt 22 giây xem cầu Rồng phun lửa, phun nước hay nghỉ. Muốn xem ngay thì đặt `BEN_DRAGON=fire` hoặc `water`.

## Đổi chỗ app

`Sources/Slide.swift`: `Slip` là độ lệch tạm của một ô, `Lifted` là biểu tượng đang cầm. Bố cục nhảy ngay về chỗ mới, `DockController.glide` kéo độ lệch về 0 theo lò xo. `BEN_KEO=1` tự kéo một app sau 4 giây để xem.

## Thêm theme

Theme mới phải nằm trong đúng một nhóm của `ThemeGroup`, có bài tự kiểm tra cho việc này. Chữ dùng SF Pro, không đặt kiểu chữ riêng cho từng theme.

Khai báo trong `Sources/Catalog.swift`, vẽ nền tĩnh ở `Backdrop` trong `Sources/Scene.swift`, cảnh động ở `Pen` trong `Sources/Sights.swift`. Các mảnh hình (tàu, người, nhà, cây, thuyền) nằm trong `Art.swift`, `Art2.swift`, `Art3.swift`.

Mười theme thêm ngày 2026-12-30 (Hà Nội, Sài Gòn, Điện Biên Phủ, Huế, Đà Lạt, Cyberpunk, Đế chế, Thảo nguyên, Khủng long, Không gian): công trình ở `Cities.swift`, mảnh hình phong cách ở `Styles.swift`, cảnh và nền dock (`Backdrop.more`) ở `Sights2.swift`. Công trình vẽ theo ảnh thật trên Wikimedia Commons. Voi, hươu cao cổ, khủng long, tên lửa... là hình Fluent Emoji (MIT) ở `Assets/cast`, gọi bằng `beast` hoặc `Art.cast`, xoay sắc độ bằng `hue`.

Nhóm Lịch sử Việt Nam (bản 1.1): mảnh hình ở `History.swift`, `History2.swift`, `History3.swift`, cảnh và nền ở `Sights3.swift`. Người dựng bằng `Art.troop` (áo, quần, `Hat`, `Arm`), rồng bằng `Pen.dragon` theo các điểm của `Pen.coil`. `BEN_SU=1` kèm `--art-sheet` để xem các mảnh này.

Dùng `scoped`, đừng dùng `drawLayer`, trừ khi cần làm mờ: `drawLayer` mở thêm một lớp vẽ trên GPU cho từng mảnh hình.

Xem hình mà không cần mở dock (`Dockie` là tệp chạy trong gói app):

- `Dockie --swatches out.png` vẽ các ô chọn theme
- `Dockie --scene-sheet out.png 71 caurong tau` vẽ cảnh ở giây 71
- `BEN_W=1000` kèm `--scene-sheet` để xem dock ngắn; `Dockie --art-sheet out.png 3 x` vẽ mảnh hình của mười theme mới
- `Dockie --art-sheet out.png 2` và `Dockie --pet-sheet out.png 2` vẽ từng mảnh hình và các con thú
- `Dockie --pet-panel out.png` vẽ bảng nuôi thú
- `Dockie --promo`, `--promo-tile`, `--promo-pet` xuất dock, tiện ích, thú nền trong suốt để làm ảnh giới thiệu (cú pháp ở đầu `Sources/Promo.swift`, luôn kèm `BEN_HOME` tạm)

## Ký và quyền

`build.sh` ký bằng chứng chỉ Apple Development có sẵn trong máy, nhờ vậy quyền Trợ năng, quay màn hình và micro không mất sau mỗi lần cài. Máy không có chứng chỉ thì ký tạm, khi đó phải cấp lại quyền sau mỗi lần cài.

Mission Control chạy trong tiến trình Dock của macOS nên không tắt hẳn Dock cũ được. Dockie thu nó còn cỡ 1 và tự hiện lên che khi Mission Control mở (`SystemDock.barShowing`).

Tệp chạy tên `Dockie`, thư mục cài đặt là `~/Library/Application Support/Dockie`. Kiểm tra số thông báo: `open -n "/Applications/Dockie.app" --args --badges /tmp/so.txt`.

## Tiện ích

Cài đặt, mục Tiện ích: kéo thẻ xuống dock để thêm, kéo trên dock để đổi chỗ, kéo ra ngoài để bỏ. Cỡ từ 1×1 tới 4×1, lưu theo từng không gian (`Workspace.spans`). Cách bày từng cỡ ở `Sources/Tiles.swift`, kéo thả và bảng chọn ở `Sources/Arrange.swift`. Xem mọi cỡ: `Dockie --tile-sheet out.png caurong`.

## Ẩn hiện và kiểm tra
- Dock vẫn hiện khi đang mở bảng, trình đơn, kéo thả, Mission Control, màn chào hoặc khi Cài đặt ở phía trước tại trang **Giao diện → Dock** hay **Tiện ích**. Các trang Cài đặt khác không giữ dock.
- Tiến trình canh trả Dock macOS nếu app bị tắt đột ngột. `dock-chu.txt` ghi app nào đang nhận việc, `dock.lock` để hai bên không sửa Dock cùng lúc.
- `BEN_SELFTEST=1` chạy 86 bài tự kiểm tra, `BEN_SELFTEST=thu` chạy 32 bài về thú; chạy cùng lúc được (in `OK`/`HONG`, xong in `HET`). `BEN_SOAK=1` đổi dồn theme, cỡ, không gian và in bộ nhớ. `BEN_FPS=1` in nhịp vẽ, CPU, khung trễ. Luôn chạy kèm `BEN_HOME` tạm và `BEN_MOUSE=none`.

## Ghi âm, chụp, quay
- `Sources/Audio.swift`: danh sách thiết bị, bộ ghi (micro qua AVCapture, tiếng máy qua ScreenCaptureKit, cả hai thì trộn), nối với app Ghi âm. "Đầu ra" ghi tiếng đang phát và đổi luôn loa của macOS.
- Tiếng máy, chụp và quay cần quyền Ghi màn hình. Bật quyền xong app tự mở lại (`--can-capture` để hỏi, `--panel capture` để mở lại bảng, `--relaunch-test` để thử).
- Khi tắt tự chép lời và chỉ ghi micro, có thể để Voice Memos tự ghi và tự lưu, qua phím tắt "Dockie Voice Memos" (`tools/shortcut.py`, ký lúc chạy): có đầu vào thì bắt đầu, không có thì dừng. Có tiếng máy thì Dockie tự ghi vào thư mục Nhạc. Lệnh nhập tệp `RCImportRecording` là lệnh nội bộ, Shortcuts không cho thêm. Gọi phím tắt bằng mã định danh vì tên bị lưu dạng dấu tách rời. `BEN_MEMOS=1` để thử khi có BEN_HOME. Không ghi thẳng vào thư mục dữ liệu của app đó.
- Thử: `BEN_SNDTEST=mic|may|mic+may|mic=<tên>`, `BEN_RECTEST=may+mic`, `BEN_SHOTRECT=x,y,w,h`, `BEN_NOACCESS=1` xem màn xin quyền. Chạy từ dòng lệnh sẽ mượn quyền của Terminal/Claude; muốn thử đúng quyền của app thì dùng `open -n --env`.

- `Sources/Transcription.swift` xử lý lần lượt các bản ghi, cố định mô hình theo mỗi yêu cầu. `RecordingSettings.swift` hiển thị kết quả và quản lý tải ngôn ngữ Apple. `TinyASR.swift` và `AppleSpeech.swift` đọc từng phần của bản ghi qua AVFoundation.

## Nhảy khi có thông báo

`Sources/Bell.swift`. App đọc số trên Dock macOS mỗi 1,5 giây (`Apps.took`); số tăng thì `DockController.ring` cho biểu tượng nhảy 5 nhịp. Dock đang ẩn hoặc bị app toàn màn hình che thì mở một cửa sổ nhỏ (`BellPanel`) ở mép dưới, chuyển động do Core Animation chạy. Không nhảy: app đang ở phía trước, app vừa mở dưới 15 giây, 10 giây đầu sau khi Dock macOS khởi động lại, app không có trên dock. App chỉ gửi banner mà không gắn số thì không nhận ra được. Thử: `BEN_RING=<đường dẫn app>`; xem vì sao nhảy hay không: `BEN_LOG=1`.

## Chừa chỗ cho dock

`Sources/Room.swift`. macOS chỉ chừa chỗ cho Dock của chính nó. Ở chế độ Luôn hiện, cửa sổ chạm đáy được co chiều cao qua Trợ năng cho vừa phía trên dock; cửa sổ kéo quá đáy hoặc chưa chạm đáy thì để yên; đổi chế độ thì trả lại chiều cao cũ. Khoảng cách tính từ độ cao cảnh của từng theme (`Room.skyline`, thêm theme có cảnh thì thêm số ở đây) và chiều cao của thú. Thử trên một cửa sổ riêng: `BEN_ROOM_PID=<pid>`, mở bằng `open -n --env` để có quyền.

## Tự cập nhật

`Sources/Update.swift` kiểm tra các bản phát hành công khai, ổn định của [DoanNguyenTrong/dockie](https://github.com/DoanNguyenTrong/dockie/releases). Chọn hỏi trước khi cài, tự động cập nhật hoặc tắt kiểm tra trong **Cài đặt → Chung → Cập nhật**. Chạy `Tests/run.sh Tests/UpdaterTests.swift` để thử với dữ liệu giả.

Trước khi cài, Dockie đối chiếu chữ ký với bản đang chạy, kiểm tra mã định danh `app.dockie.mac` và yêu cầu `CFBundleShortVersionString` trùng với phiên bản công bố và mới hơn bản hiện tại. Bản ký tạm (ad hoc) chỉ báo khi có bản mới để người dùng tự cài. Dockie đợi ghi âm, quay màn hình và chép lời hoàn tất. Từ bản 1.3.3, khi cập nhật trong ứng dụng, Dockie chuyển kết quả chép lời đã hoàn tất sang tiến trình mới qua đường ống ẩn danh. Kết quả vẫn nằm trong bộ nhớ và không đi qua bảng nhớ tạm.

### Đóng gói bản cập nhật

Đặt phiên bản trong `build.sh` theo dạng `X.Y` hoặc `X.Y.Z`. Gói cập nhật cần bản dựng ký bằng chứng chỉ. Dùng biến `SIGN_ID` để chọn cùng danh tính ký với bản đã phân phối. Từ thư mục gốc của dự án, chạy

```sh
./build.sh
./tools/package-update.sh
```

Lệnh thứ hai đóng gói `build/Dockie.app` đã dựng thành `build/Dockie-<phiên bản>.zip`, giải nén thử và kiểm tra lại chữ ký, tệp thực thi cùng `Info.plist`. Việc phát hành trên GitHub thực hiện thủ công. Dùng thẻ `vX.Y` hoặc `vX.Y.Z` và đính kèm tệp `Dockie-X.Y.zip` hoặc `Dockie-X.Y.Z.zip` tương ứng. Trình cập nhật bỏ qua bản nháp và bản thử nghiệm.

Hộp thoại trong `Sources/Ask.swift` hiện ghi chú bản mới và cho phép hoãn cập nhật. Khi kiểm tra nguồn, dùng dữ liệu giả trong bộ kiểm thử. Bản cài đặt chỉ sử dụng kho Dockie.

## Khả năng tương thích

Dockie dùng các API nhận dạng giọng nói của macOS 26 và bản TinyASR cho Apple silicon. Nhánh dev giữ các lớp tương thích của Dock Studio trong mã nguồn, nhưng chỉ dựng bản arm64 cho macOS 26. Lệnh `--backdrops` đo thời gian vẽ nền. `BEN_OLD=1` và `BEN_INTEL=1` dùng để thử riêng các nhánh tương thích.

## App bị kẹt

`Sources/Pulse.swift`. Một luồng riêng gõ vào vòng lặp chính mỗi giây. Kẹt 6 giây thì ghi `~/Library/Logs/Dockie/ket-*.txt` (bước đang làm, máy, macOS, màn hình, mẫu của `sample`); kẹt 45 giây thì trả Dock macOS, thoát và mở lại một lần ở chế độ nhẹ. Thử bằng `BEN_HANG=60 BEN_HANG_LIMIT=12`; `BEN_MODAL=1` để chắc rằng hộp thoại mở lâu không bị tính là kẹt. Gõ vào vòng lặp chứ không vào `DispatchQueue.main`, vì hàng đợi chính đứng im khi menu mở từ trong nó.

## Toàn màn hình

`Sources/Full.swift`. Dock thuộc mọi Space nên macOS vẫn đặt nó lên trên app toàn màn hình; phải tự ẩn. `space`: Space của nút xanh, hỏi bằng `CGSCopyManagedDisplaySpaces` (lệnh nội bộ, lấy qua `dlsym`; không có thì dock dùng `.fullScreenNone`). `cover`: cửa sổ lớp thường phủ kín cả màn hình và thanh menu đã ẩn. Phải đủ cả hai điều kiện, vì có app đặt sẵn một tấm trong suốt phủ màn hình.

## Hạn mức AI

`Sources/Quota.swift`. Codex: `codex app-server`, gọi `account/rateLimits/read`. Claude: `claude -p /usage --output-format json`, đọc các dòng "Current session" và "Current week"; đây là chữ cho người đọc nên có thể đổi theo bản Claude Code. Không đọc file đăng nhập hay Keychain. Hỏi mười phút một lần khi thẻ ở trên dock. `BEN_QUOTA=1` dùng số mẫu.
