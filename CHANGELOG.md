# Nhật ký cập nhật

## Dockie 1.3.3

- Từ bản này, Dockie cho phép cập nhật ngay khi đã chép lời xong. Bản chép lời tạm vẫn có trong mục **Ghi âm** sau khi cập nhật, không cần sao chép hay xoá trước.

## [Dockie 1.3.2](https://github.com/DoanNguyenTrong/dockie/releases/tag/v1.3.2) (02/01/2027)

- Trong mục **Gần đây** của tiện ích **Chụp và quay màn hình**, bấm biểu tượng sao chép ở góc trên bên phải ảnh để chép ảnh gốc vào bảng nhớ tạm, kể cả khi đã tắt chế độ tự động chép ảnh.
- Khi mở nhiều bản của cùng một ứng dụng như Chrome, mỗi bản có một biểu tượng trên dock. Rê chuột lên biểu tượng để xem số thứ tự. Các lệnh chuyển ứng dụng, ẩn và thoát áp dụng riêng cho bản đã chọn.
- Dockie vẫn giữ một mục ghim cho mỗi ứng dụng và tự phát hiện các bản đang chạy ngay cả khi macOS không báo lúc mở.

## [Dockie 1.3.1](https://github.com/DoanNguyenTrong/dockie/releases/tag/v1.3.1) (31/12/2026)

- Biểu tượng mới của Dockie có chữ D màu trắng trên nền xanh, nằm giữa hai ô ứng dụng màu cam và xanh ngọc.
- Đổi tên ứng dụng thành Dockie, giữ cấu hình cũ và hỗ trợ chọn tiếng Việt hoặc tiếng Anh ngay trong Cài đặt.
- Đưa **Chung** lên đầu thanh bên trong Cài đặt. Mục này tập hợp các tuỳ chọn về cách hoạt động của dock, mở cùng máy và cập nhật.
- Tách nhóm **Giao diện** thành hai trang **Dock** và **Trình chuyển ứng dụng**. Mỗi trang có khung xem trước và tuỳ chọn riêng để bật tính năng, chọn chủ đề, cỡ biểu tượng, mức phóng to, cách hiện tên ứng dụng và con thuyền ở cảnh Bến sông.
- Thêm ô tìm kiếm, bộ lọc theo nhóm và hai nút chuyển chủ đề trên cả hai trang Giao diện. Nhấn ⌘F để tìm bằng tiếng Anh hoặc tiếng Việt có dấu hay không dấu.
- Mặc định hiện dock trên mọi màn hình khi cài mới. Giữ lựa chọn cũ khi nâng cấp. Sửa cách gọi dock ở mép dưới và nhận biết ứng dụng toàn màn hình trên từng màn hình.
- Bảng ⌘Tab giữ một hàng biểu tượng, có thể hiện số thông báo và tên ứng dụng đang chọn bên dưới. Các cảnh động tuân theo tuỳ chọn Giảm chuyển động của macOS.
- Giao diện ⌘Tab cần quyền Trợ năng. Bảng co giãn theo cỡ biểu tượng. Dockie xử lý phím tắt và các cú bấm trên bảng thu gọn từ 56 đến 127 pt. Ở 128 pt, macOS xử lý việc chuyển ứng dụng. Dockie xuất hiện trong bảng này khi bạn mở Cài đặt hoặc màn hình chào.
- Đổi tiện ích **Nhạc** thành **Trình phát**, giữ nguyên vị trí và kích thước. Tiện ích tự nhận diện ứng dụng đang phát âm thanh, cho chọn nguồn hoặc thẻ trình duyệt và hiện nút điều khiển khi rê chuột lên tiện ích ba ô.
- Sửa lỗi nút phát của Safari đổi lại thành nút tạm dừng sau năm giây. Khi có quyền Trợ năng, Dockie kiểm tra biểu tượng âm thanh trên thanh công cụ của Safari để biết khi nào trình duyệt đã ngừng phát.
- Nút phát và tạm dừng phản hồi ngay trên dock và trong bảng Trình phát. Dockie kiểm tra lại trạng thái phát và giữ ứng dụng vừa tạm dừng để bạn có thể phát tiếp.
- Chuyển ghi âm thành văn bản ngay trên Mac với Telegram TinyASR đi kèm hoặc Apple Speech. Chọn ngôn ngữ nói, xem và sao chép lời ngay khi đang ghi. Dockie lưu bản chép lời hoàn chỉnh sau khi dừng.
- Thêm tuỳ chọn **Tự nhận diện** ngôn ngữ nói bằng TinyLID ngay trên máy.
- Tắt **Lưu âm thanh** để chỉ lấy văn bản hoặc bấm **Bỏ âm thanh** trong lúc ghi bằng Dockie để dừng và xoá tệp đang ghi.
- Kiểm tra bản phát hành ổn định từ [DoanNguyenTrong/dockie](https://github.com/DoanNguyenTrong/dockie/releases). Dockie đối chiếu chữ ký, mã định danh ứng dụng và phiên bản trước khi cài.
- Tích hợp tiện ích hạn mức Claude và Codex, tự ẩn dock ở chế độ toàn màn hình, khôi phục khi ứng dụng bị kẹt và tuỳ chọn hỏi trước khi cài cập nhật.

## Lịch sử Dock Studio

Các phiên bản bên dưới thuộc dự án gốc. Bản Dockie trên nhánh dev dùng Apple silicon và macOS 26 để hỗ trợ chép lời trực tiếp.

## 1.2.1 (31/12/2026)

- Hỏi trước khi cập nhật, kèm ghi chú bản mới. Bấm một nút là tự cài.
- Chọn được: hỏi trước, tự cập nhật, hoặc không kiểm tra.
- Sửa lỗi dock đè lên app và video toàn màn hình.
- Đang toàn màn hình, giữ chuột ở mép dưới để gọi dock.

## 1.2 (31/12/2026)

**Chạy trên máy đời cũ hơn**

- Một gói dùng chung cho mọi máy Mac. Chip Intel từ macOS 12.3 Monterey, chip Apple từ macOS 14 Sonoma. Bản 1.1 chỉ chạy trên chip Apple với macOS 26.
- Máy trước macOS 26 không có Liquid Glass thì hai giao diện kính dùng kính mờ của macOS.
- Mục mới trong Cài đặt, thẻ Dock: Độ mượt của cảnh. Mặc định là 60 hình mỗi giây; riêng máy Intel không theo kịp thì tự xuống 30 rồi thử lên lại sau.
- macOS 12 không cho app thu tiếng của máy, nên ghi âm và quay màn hình trên đó chỉ thu được micro. Quay một cửa sổ thì chọn từ danh sách.
- Bản cho Intel và macOS 12 đến 15 mới được thử giả lập trên máy chip Apple, chưa thử trên máy thật. Gặp lỗi thì báo ở mục Issues.

**Hạn mức AI**

- Tiện ích mới cho biết Claude và Codex đã dùng bao nhiêu phần trăm và bao giờ làm mới, có bốn cỡ.
- Cần có Claude Code, và Codex hoặc app ChatGPT, đã đăng nhập trên máy. App không đọc mật khẩu hay mã đăng nhập.

**Khi app bị kẹt**

- Kẹt quá 6 giây thì app ghi một tệp chẩn đoán vào `~/Library/Logs/Dock Studio`. Tệp nằm trên máy bạn, app không tự gửi đi đâu.
- Kẹt quá 45 giây thì app trả lại Dock của macOS, thoát rồi tự mở lại một lần với giao diện nhẹ nhất.
- Lúc mở, app không còn đứng chờ Dock của macOS khởi động lại.

**Sửa lỗi**

- Dock không còn tụt xuống vài điểm mỗi khi macOS gọi Dock cũ lên, thường là lúc có app cần chú ý.
- Cầu Rồng: lửa, khói và nước không còn bị cắt ở mép trái và mép trên của cảnh.

## 1.1 (31/12/2026)

**Lịch sử Việt Nam**

Nhóm giao diện mới gồm 10 cảnh, xếp theo dòng thời gian. Chọn trong Cài đặt, mục Giao diện.

- Lạc Long Quân: rồng biển, bọc trăm trứng, năm mươi con theo cha xuống biển, năm mươi con theo mẹ lên núi.
- Trống đồng: mặt trống có ngôi sao 14 cánh nhô lên như mặt trời, chim Lạc, thuyền chiến, người múa đội mũ lông chim.
- Thánh Gióng: ngựa sắt phun lửa, roi tre, bụi tre đằng ngà.
- Âu Lạc: thành Cổ Loa ba vòng luỹ, nỏ thần bắn từng loạt tên, rùa vàng Kim Quy.
- Hai Bà Trưng: hai bà cưỡi voi ra trận giữa cờ và trống.
- Bạch Đằng: nước sông lên xuống, lúc triều rút thì bãi cọc nhô lên, thuyền giặc nghiêng và bốc cháy.
- Thăng Long: rồng vàng thời Lý, chùa Một Cột, tháp Báo Thiên.
- Chăm Pa: tháp theo mẫu Po Klong Garai, vũ nữ Apsara, trống ghi năng, đoàn rước lễ Katê.
- Quang Trung: tượng binh, cờ đào, ván rơm và hoả hổ đánh đồn Ngọc Hồi.
- Triều Nguyễn: điện Thái Hoà, vua ngự ngai, bá quan lần lượt cúi lạy.

**Đổi chỗ app**

- Kéo app sang chỗ khác thì các app còn lại trượt nhường chỗ. Thả tay thì app bay về ô mới và lún nhẹ khi chạm.
- Bỏ ghim thì biểu tượng thu nhỏ rồi biến mất, dock khép lại dần. App mới mở thì lớn dần lên.
- Máy bật Giảm chuyển động thì mọi thứ đổi chỗ ngay, không có hiệu ứng.

**Nhẹ máy hơn**

- Mỗi khung hình tốn ít việc cho CPU hơn: Đà Lạt giảm 43%, Cầu Rồng 38%, Bến sông 20% so với bản 1.0. Cảnh vẫn chạy 60 hình mỗi giây.

## 1.0 (30/12/2026)

Bản phát hành đầu tiên.

Gói tải về được thay chiều 30/12/2026: thẻ Nhạc hiện đúng bài đang phát trên Chrome, cửa sổ dừng được giữa cảnh và thú, cầu Rồng phun lửa và phun nước, khói núi lửa vẽ lại. Số bản vẫn là 1.0 nên app không tự cập nhật: nếu bạn đã cài trước đó, hãy tải lại.

**Dock**

- 34 giao diện, chia theo chủ đề: Địa điểm, Thiên nhiên, Đời thường, Lễ Tết, Pixel, Thế giới khác, Nền đơn giản, Chất liệu.
- Mọi giao diện dùng chung chữ SF Pro.
- Cầu Rồng Đà Nẵng phun lửa hoặc phun nước ngẫu nhiên. Núi lửa thời tiền sử có cột khói cuộn theo gió.
- Ba kiểu ẩn hiện: luôn hiện, tự ẩn, hoặc né cửa sổ. Khi luôn hiện, cửa sổ phóng to hoặc xếp chạm đáy dừng lại phía trên dock.
- Cửa sổ dừng được ngay giữa cảnh và thú: mép dưới khuất sau hàng cây, phong cảnh và thú vẫn nằm trên cửa sổ. Chọn trong Cài đặt, mục Dock, dòng "Cửa sổ dừng ở đâu".
- Hiện số thông báo trên biểu tượng app. App có thông báo mới thì biểu tượng nhảy, kể cả khi dock đang ẩn.
- Bấm chuột phải vào app thì ra menu của chính app đó: các cửa sổ, lệnh tạo mới, mở gần đây, nút phát nhạc, và toàn bộ lệnh trên thanh menu.
- Mở cùng máy, bật tắt trong Cài đặt.

**Tiện ích**

- 10 tiện ích, kéo thả để thêm, đổi chỗ, bỏ. Nhiều thẻ chỉnh được từ 1×1 tới 4×1.
- Xem và điều khiển bài đang phát từ Spotify, Apple Music, YouTube, YouTube Music, SoundCloud, VLC và nhiều trình phát khác. Spotify và Apple Music có lời bài hát.
- Chụp màn hình, quay màn hình và ghi âm ngay trên dock.

**Thú nuôi**

- 8 bạn thú, nuôi được ba con một lúc.
- Sáu trò chơi: ném bóng, cần câu lông vũ, đuổi bướm, bong bóng, trốn tìm và nhảy múa.
- Đang chơi, cho ăn hay vuốt ve thì dock chờ xong rồi mới ẩn. Không muốn xem nữa thì bấm sang cửa sổ khác.

**Tự động cập nhật**

- App hỏi GitHub vài giờ một lần, tải bản mới, kiểm chữ ký rồi cài lúc bạn không dùng máy. Tắt được trong Cài đặt, mục Chung.

**Cần biết**

- Số thông báo, biểu tượng nhảy, menu của từng app và việc cửa sổ dừng trên dock cần quyền Accessibility.
- Menu riêng mà app chỉ gửi cho Dock của Apple thì macOS không cho đọc, nên có thể thiếu vài mục so với Dock gốc.
- Xem bài trên Chrome, Safari, Edge, Brave, Arc: phát nhạc rồi mở thẻ Nhạc, bấm "Cho phép đọc tên bài". Với Firefox, app chỉ thấy tab đang mở.
- Trên trình duyệt, app không tua được và không có lời bài hát. Mở nhiều tab nhạc cùng lúc thì app có thể đoán nhầm tab.
- App bỏ qua cửa sổ ẩn danh của Chrome. Safari không cho biết cửa sổ nào là riêng tư, nên bài phát trong đó vẫn hiện.
- Biểu tượng chỉ nhảy khi app có trên dock và có gắn số đỏ. App chỉ hiện banner thì không.
- Khi tự cập nhật, app mở lại nên bảng nhớ tạm bị xoá.
