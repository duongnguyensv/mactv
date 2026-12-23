# macTV · GoTV Offline

Bộ gõ tiếng Việt cho macOS, phát triển từ [GoTV của isthaison](https://github.com/isthaison/gotv), dựa trên phiên bản [0.9.42, commit 95cf6d5](https://github.com/isthaison/gotv/commit/95cf6d58fd723ad38dec7f2a03adb18eb4af827e). Cảm ơn tác giả và những người đóng góp cho GoTV. Mã nguồn dự án giữ giấy phép [MIT](LICENSE).

## Những thay đổi trong macTV

| Tính năng | Cách dùng |
| --- | --- |
| Telex, VNI, gõ tắt và emoji | Chọn kiểu gõ trong menu **GoTV Offline**. Dùng Tab để mở rộng mục gõ tắt hoặc emoji đã cấu hình. |
| Gõ trực tiếp | Không hiển thị bảng dự đoán từ hay gạch chân khi đang soạn. Có thể sửa dấu khi đưa con trỏ về trong từ. |
| Khôi phục từ tiếng Anh | Với Telex, nhấn Space để khôi phục chuỗi phím gốc nếu từ có trong từ điển tiếng Anh và chữ đang hiện không có trong từ điển tiếng Việt. Ví dụ, gõ `perfect` có thể hiện `pềct` và trở về `perfect` khi nhấn Space. |
| Chuyển Việt/Anh | Nhấn rồi thả **Control + Shift** để chuyển giữa GoTV Offline và ABC. Giữ cả hai nguồn nhập trong danh sách macOS. |
| Lịch sử clipboard | **Option + Command + V** mở tối đa 20 mục văn bản gần nhất. Chọn một mục rồi nhấn **Command + V** để dán. Có thể tạm dừng hoặc xóa lịch sử trong menu. |

GoTV Offline dùng InputMethodKit và không cần quyền Accessibility. Từ điển có sẵn trong ứng dụng. Bản macTV bỏ cập nhật mạng và học từ. Clipboard dùng RAM, tự xóa khi GoTV thoát hoặc khởi động lại.

## Cài đặt

### Tải bộ cài Universal

**[Tải macTV Universal (.dmg)](https://github.com/duongnguyensv/mactv/releases/latest/download/macTV-Universal.dmg)** · [GitHub Releases](https://github.com/duongnguyensv/mactv/releases)

Mở tệp DMG vừa tải và chạy `GoTV Offline.pkg`. Gói này dành cho Apple Silicon và Intel, yêu cầu macOS 11 trở lên và quyền quản trị. Sau đó bật nguồn nhập theo hướng dẫn bên dưới. Bộ cài nội bộ chưa được Apple notarize. Nếu macOS yêu cầu xác nhận, xem [hướng dẫn của Apple về mở phần mềm trên Mac](https://support.apple.com/vi-vn/102445).

### Tự build từ mã nguồn

Cài Xcode Command Line Tools và [Homebrew](https://brew.sh/) cho kiến trúc của máy. Homebrew chỉ dùng lúc build. Các lệnh sau tạo một ứng dụng cho kiến trúc hiện tại. Phiên bản macOS tối thiểu của bản tự build phụ thuộc vào các thư viện Homebrew đang dùng.

```sh
xcode-select --install
brew install glib pcre2 gettext pkgconf
git clone https://github.com/duongnguyensv/mactv.git
cd mactv
bash build-offline.sh
mkdir -p "$HOME/Library/Input Methods"
ditto 'build/GoTV Offline.app' "$HOME/Library/Input Methods/GoTV Offline.app"
```

### Bật và sử dụng

1. Mở **Cài đặt hệ thống → Bàn phím → Nguồn nhập**. Trong các phiên bản mới, chọn **Sửa** ở mục **Nhập văn bản**.
2. Nhấn **+**, tìm **GoTV Offline** trong danh sách tiếng Việt rồi thêm. Nếu chưa thấy, đăng xuất và đăng nhập lại.
3. Chọn **GoTV Offline** từ menu nguồn nhập. Gõ `tieengs Vieetj` ở chế độ Telex để thử.

## Phạm vi dự án

macTV phát triển và kiểm thử phần macOS. Kho mã giữ các tệp GoTV gốc để dễ đối chiếu. Báo lỗi riêng cho macTV ở [Issues](https://github.com/duongnguyensv/mactv/issues).
