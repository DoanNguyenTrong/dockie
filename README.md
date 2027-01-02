<img src="Assets/DockieIcon.png" alt="Dockie" align="right" width="96" height="96">

# Dockie

Give the Dock and the macOS **⌘Tab** app switcher different animated themes. Record audio or copy a live transcript from the Dock. Speech recognition runs on your Mac.

**[English guide](docs/GETTING-STARTED.md)** · **[Tiếng Việt](#tiếng-việt)** · [Changelog](CHANGELOG.md) · [Project plan](docs/PLAN.md)

## Get Dockie 1.3.2

[Download Dockie for Apple silicon](https://github.com/DoanNguyenTrong/dockie/releases/download/v1.3.2/Dockie-1.3.2.zip) · [Release notes](https://github.com/DoanNguyenTrong/dockie/releases/tag/v1.3.2)

Requires macOS 26 or later. This build uses an Apple Development certificate and has not been notarized. If you already have Dockie, choose **Settings → General → Updates → Check Now**. In-app installation requires a matching signing identity.

## Try the development build

The latest development source is on [`dev`](https://github.com/DoanNguyenTrong/dockie/tree/dev). Use an Apple silicon Mac running macOS 26 or later, Xcode 26 or its Command Line Tools, Git and [Rust with Cargo](https://rustup.rs/).

```bash
git clone --branch dev --single-branch https://github.com/DoanNguyenTrong/dockie.git Dockie
cd Dockie
./build.sh
open build/Dockie.app
```

The first build downloads the [TinyASR source and speech models](https://github.com/dkaraush/tinyasr/tree/c2e03f26442ab2e4b9e14c3919a85eede2f86d84). Subsequent builds reuse the cache inside `build/`. To install the app in `/Applications`, quit your running copy and run `./build.sh install`.

## Find your settings

Open **Settings** from the Dockie menu bar icon, even when both the dock and switcher are disabled. To switch to English, choose **Chung → Ngôn ngữ → English**.

| Where | What you can do |
| --- | --- |
| **General** | Choose the language, login behavior, display placement, dock visibility and updates. |
| **Appearance → Dock** | Pick a theme, change icon size and hover magnification, show names and pets, or turn off the dock. |
| **Appearance → App Switcher** | Enable the ⌘Tab theme and choose its own icon size, magnification, badges and selected app name. Grant Accessibility to use the themed switcher. |
| **Widgets** | See **In Use** in dock order and choose new widgets from **Available**. Each workspace has its own selection. The optional AI Usage widget reads usage limits through installed Claude Code and Codex tools. |
| **Recordings** | Choose Telegram TinyASR or Apple Speech. Switch models and languages in the widget, or choose **Auto-detect**. Copy the text as you speak. |

On either Appearance page, click **Browse** or press **⌘F**. Search in English or Vietnamese, with or without accents. Filter by category, click a preview or use the arrows to cycle through matches. Each page remembers its own theme.

The **App Switcher → Icon size** slider resizes the whole row. At **128 pt**, macOS handles ⌘Tab. At **56–127 pt**, Dockie handles the shortcut and clicks on the smaller row. Release Command to switch, or press Escape to cancel.

For an external monitor, enable **General → Show on all displays**. New installations turn this on by default. If the dock is hidden, move the pointer to the bottom center of that screen.

The **Media** widget follows audio from apps across your Mac. Hover over the default three-cell widget for playback controls. Click the title or artwork to open the panel, then choose an app or **Automatic** at the top. For apps without direct controls, [macOS routes media keys to the active player](docs/GETTING-STARTED.md#control-media).

For **text only**, turn on **Auto-transcribe** and turn off **Save audio** before starting. **Discard audio** stops a Dockie recording, removes the audio and keeps the live transcript available to copy. Dockie keeps the text through in-app updates starting with 1.3.3. Copy it before starting another recording or quitting manually.

Dockie checks [stable GitHub releases](https://github.com/DoanNguyenTrong/dockie/releases) for signed updates. Choose **Ask First**, **Update Automatically** or **Don’t Check** under **General → Updates**. Development commits are available by building from source.

## Tiếng Việt

Dockie mang phong cảnh, tiện ích và thú nuôi lên thanh dock. Bạn có thể chọn giao diện động riêng cho thanh dock và bảng chuyển ứng dụng ⌘Tab của macOS.

**[Tự dựng Dockie](#tự-dựng)** · Máy Mac chip Apple (M1 trở lên) · macOS 26 trở lên · [Có gì mới](CHANGELOG.md)

![Mười giao diện lịch sử Việt Nam](docs/09-lich-su.png)

![Dockie đang chạy với năm giao diện](docs/dock-studio.gif)

| | | |
|---|---|---|
| ![Kéo thả](docs/06-keo-tha.png) | ![Thành phố](docs/02-thanh-pho.png) | ![Nhập vai](docs/03-nhap-vai.png) |
| ![Các bộ khác](docs/04-chat-viet.png) | ![Tiện ích](docs/05-tien-ich.png) | ![Thú nuôi](docs/07-thu-nuoi.png) |

## Bắt đầu

- **Chung** đứng đầu thanh bên trong **Cài đặt**. Tại đây bạn có thể chọn Tiếng Việt hoặc English, chỉnh cách ẩn hiện dock, thay Dock của macOS, chỉnh độ mượt của cảnh, quản lý việc mở cùng máy và kiểm tra cập nhật. Bạn cũng có thể chọn ngôn ngữ ở màn hình chào.
- **Giao diện** có hai trang **Dock** và **Trình chuyển ứng dụng**. Mỗi trang có công tắc riêng và cho bạn chọn chủ đề, cỡ biểu tượng, mức phóng to, cách hiện tên ứng dụng và con thuyền ở cảnh Bến sông. Rê chuột qua các biểu tượng trong khung xem trước để thử.
- Bấm **Duyệt** hoặc nhấn **⌘F** để tìm chủ đề bằng tiếng Việt có dấu, không dấu hoặc tiếng Anh. Chọn nhóm để lọc, bấm vào hình để áp dụng hoặc dùng hai nút mũi tên để thử lần lượt.
- Để dùng dock trên màn hình ngoài, bật **Chung → Hiện trên mọi màn hình**. Tuỳ chọn này mặc định bật khi cài mới. Khi dock ẩn, đưa con trỏ đến giữa mép dưới màn hình đó.
- **Trình chuyển ứng dụng** mặc định tắt. Bật tính năng này và cấp quyền **Trợ năng** cho Dockie để dùng giao diện đã chọn cho ⌘Tab, kể cả khi tắt dock. Các biểu tượng nằm trên một hàng. Bạn có thể hiện tên ứng dụng đang chọn bên dưới, phóng to biểu tượng đó và bật số thông báo riêng cho bảng ⌘Tab. Các cảnh động tuân theo tuỳ chọn **Giảm chuyển động** của macOS.

  **Cỡ biểu tượng** thay đổi cả chiều rộng và chiều cao của bảng. Ở 128 pt, macOS xử lý ⌘Tab. Từ 56 đến 127 pt, Dockie sắp xếp ứng dụng theo lần dùng gần nhất và xử lý phím tắt, thao tác bấm trên bảng thu gọn. Thả Command để chuyển ứng dụng hoặc nhấn Escape để huỷ. Nếu chưa cấp quyền Trợ năng, macOS dùng bảng mặc định. Dockie có mặt trong bảng này khi cửa sổ Cài đặt hoặc màn hình chào đang mở.

- **Tiện ích** — Mục **Đang dùng** theo thứ tự trên dock của không gian hiện tại. Mục **Có thể thêm** chứa các tiện ích còn lại. Bấm **Thêm** hoặc **Bỏ** để chuyển tiện ích giữa hai mục.
- **Ghi âm** — Trong **Cài đặt → Ghi âm**, chọn mô hình và ngôn ngữ nói. Telegram TinyASR có sẵn tiếng Việt, Anh, Tây Ban Nha, Ý và Bồ Đào Nha. Apple Speech dùng các ngôn ngữ macOS hỗ trợ. Chọn **Tải về** nếu máy chưa có ngôn ngữ đó.
- **Tự nhận diện** — Chọn **Ngôn ngữ → Tự nhận diện** ngay trong bảng ghi âm. Dockie dùng vài giây lời nói đầu tiên để chọn một ngôn ngữ cho cả bản ghi. TinyASR có sẵn tiếng Việt và tiếng Anh. Apple Speech cần ngôn ngữ đã cài trên máy.
- **Chỉ lấy văn bản** — Bật **Tự chép lời** rồi tắt **Lưu âm thanh** để không tạo tệp ghi âm. Khi đang ghi bằng Dockie, bấm **Bỏ âm thanh** để dừng và xoá tệp đang ghi. Từ bản 1.3.3, văn bản vẫn còn sau khi cập nhật trong ứng dụng. Hãy sao chép văn bản trước khi ghi lần nữa hoặc tự thoát Dockie.
- **Chép lời** — Bật **Tự chép lời** để xem và sao chép văn bản ngay khi đang ghi. Khi dừng, Dockie giữ bản nháp trong lúc xử lý toàn bộ tệp âm thanh. Bấm biểu tượng văn bản cạnh bản ghi để xem lại. Dockie sẽ tự ghi khi bật tuỳ chọn này vì không đọc được bản ghi do Voice Memos lưu. Tệp âm thanh và văn bản theo từng mô hình nằm ở `~/Music/Dockie`. Có thể đổi mô hình rồi chép lại cùng một bản ghi.

## Có gì trong app

- **44 giao diện.** Mười trang sử Việt từ Lạc Long Quân, trống đồng, Âu Lạc, Bạch Đằng tới Chăm Pa và triều Nguyễn. Rồi Hà Nội, Sài Gòn, Điện Biên Phủ, Huế, Đà Lạt, Cầu Rồng, Tết, sơn mài, gạch bông, Cyberpunk, Đế chế, khủng long, không gian, và các bản kính tối giản.
- **11 tiện ích trên dock.** Trình phát, lịch kèm âm lịch, đồng hồ, thời tiết, tình trạng máy, hẹn giờ tập trung, bảng nhớ tạm, ghi âm, chụp và quay màn hình, hạn mức Claude và Codex, thú nuôi.
- **Trình phát** tự nhận diện ứng dụng đang phát âm thanh. Rê chuột lên tiện ích ba ô để điều khiển. Bấm tên hoặc ảnh bìa rồi chọn ứng dụng ở đầu bảng hoặc chọn **Tự động**. Khi ứng dụng không hỗ trợ điều khiển trực tiếp, macOS chuyển phím điều khiển đến trình phát đang hoạt động.
- **Menu theo từng app.** Bấm chuột phải là có lệnh của chính app đó, gồm cửa sổ mới, tab mới, mở gần đây và cả thanh menu.
- **8 bạn thú.** Nuôi được ba con một lúc, sáu trò để chơi cùng.
- Kéo thả để thêm, đổi chỗ, bỏ app và tiện ích, các biểu tượng trượt nhường chỗ cho nhau. Dock luôn hiện, tự ẩn, hoặc né cửa sổ. Cửa sổ nằm được giữa phong cảnh và thú.

Khi bạn mở ứng dụng toàn màn hình, Dockie tự ẩn. Giữ con trỏ ở mép dưới màn hình để gọi dock lên.

## Cài đặt

[Tải Dockie 1.3.2](https://github.com/DoanNguyenTrong/dockie/releases/download/v1.3.2/Dockie-1.3.2.zip) cho máy Mac dùng chip Apple và macOS 26 trở lên. Bản này được ký bằng chứng chỉ Apple Development và chưa được Apple công chứng. Nếu đang dùng Dockie, chọn **Cài đặt → Chung → Cập nhật → Kiểm tra ngay**. Để cài đặt trực tiếp trong ứng dụng, hai bản cần có cùng danh tính ký.

Bạn cũng có thể [tự dựng Dockie](#tự-dựng). Nếu đã dùng Dock Studio, hãy thoát bản cũ trước khi mở Dockie. Lần chạy đầu, Dockie sao chép cấu hình cũ nếu có. Các bản ghi và ảnh cũ vẫn nằm ở thư mục ban đầu.

## Quyền app xin

Quyền nào không cấp thì chỉ tính năng đó không chạy. Giao diện ⌘Tab không cần quyền Ghi màn hình.

| Quyền | Dùng để |
|---|---|
| Accessibility | Xử lý ⌘Tab ở chế độ thu gọn, đọc tên và vị trí ứng dụng ở cỡ đầy đủ, hiện số thông báo, cho biểu tượng nhảy khi có thông báo mới, đọc menu của app khi bạn bấm chuột phải, co cửa sổ lại để không nằm dưới dock, và bấm dừng, chuyển bài trên trình duyệt |
| Screen Recording | Chụp, quay màn hình, ghi tiếng của máy |
| Microphone | Ghi âm, quay video kèm tiếng |
| Calendar | Hiện sự kiện kế tiếp |
| Automation | Điều khiển Spotify, Apple Music, VLC, QuickTime, đọc tên bài từ tab nhạc và video trong trình duyệt, dọn Thùng rác |

## Dữ liệu của bạn

App không có tài khoản, không quảng cáo, không thu thập dữ liệu sử dụng. Bảng nhớ tạm chỉ nằm trong bộ nhớ và mất khi tắt app. Dockie xử lý lời nói trên máy. Khi bạn yêu cầu tải mô hình Apple Speech, macOS kết nối tới Apple. Các tính năng khác dùng mạng gồm

- Thời tiết: gửi toạ độ thành phố bạn chọn, hoặc tên thành phố bạn tìm, tới [Open-Meteo](https://open-meteo.com).
- Trình phát dùng thông tin về ứng dụng đang xuất âm thanh, không thu âm. Tiện ích có thể tải ảnh bìa. Bài phát trên YouTube, SoundCloud thì hỏi đúng trang đó tên kênh và ảnh bìa. Khi tìm lời thì gửi tên bài, ca sĩ, album tới [LRCLIB](https://lrclib.net). Địa chỉ các tab khác không được lưu hay gửi đi đâu.
- Dockie kiểm tra các [bản phát hành ổn định trên GitHub](https://github.com/DoanNguyenTrong/dockie/releases). Vào **Cài đặt → Chung → Cập nhật** để kiểm tra ngay, chọn hỏi trước khi cài, tự động cài hoặc tắt kiểm tra. Trước khi cài, Dockie đối chiếu chữ ký, mã định danh ứng dụng và phiên bản.
- Khi bạn thêm tiện ích **Hạn mức AI**, Dockie hỏi các công cụ Claude Code và Codex trên máy để hiện mức sử dụng và thời gian làm mới. Các công cụ này dùng tài khoản đã đăng nhập để hỏi dịch vụ tương ứng.

## Gỡ app

Dockie chỉ đổi Dock của macOS khi bạn bật mục thay Dock. Khi thoát, app trả Dock về như cũ.

1. Thoát Dockie từ biểu tượng trên thanh menu.
2. Kéo app từ Applications vào Thùng rác.

Nếu Dock của macOS vẫn nhỏ xíu hoặc bị ẩn, mở lại app rồi thoát, hoặc chạy lệnh này trước khi xoá:

```bash
"/Applications/Dockie.app/Contents/MacOS/Dockie" --restore-dock
```

Đã lỡ xoá app thì các lệnh dưới đưa cỡ và chế độ ẩn của Dock về mặc định của macOS:

```bash
defaults delete com.apple.dock tilesize
defaults delete com.apple.dock autohide
defaults delete com.apple.dock autohide-delay
killall Dock
```

## Tự dựng

Mã nguồn mới nhất của Dockie nằm trên nhánh [dev](https://github.com/DoanNguyenTrong/dockie/tree/dev). Để tự dựng, bạn cần Xcode 26 hoặc Command Line Tools 26 trở lên, Git và [Rust ổn định](https://rustup.rs/) có Cargo. Lần đầu cần mạng để tải mã nguồn và hai mô hình [TinyASR](https://huggingface.co/TelegramMessenger/TinyASR).

Lấy mã nguồn từ **nhánh dev** bằng [các lệnh ở trên](#try-the-development-build). Từ thư mục gốc của dự án, chạy `./build.sh` để tạo `build/Dockie.app`, rồi chạy `open build/Dockie.app` để mở ứng dụng. Dùng `./build.sh install` để dựng và cài vào `/Applications`. Chi tiết ở [docs/PHAT-TRIEN.md](docs/PHAT-TRIEN.md).

## Nguồn hình

Thú nuôi và một số nhân vật dùng [Fluent Emoji](https://github.com/microsoft/fluentui-emoji) của Microsoft, giấy phép MIT ([bản gốc](Assets/fluent/LICENSE.txt)). Phần còn lại vẽ riêng cho app.

Dockie là dự án cá nhân, không liên quan tới Apple hay các thương hiệu có biểu tượng xuất hiện trong ảnh.
