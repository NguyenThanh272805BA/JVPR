<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib prefix="c" uri="http://java.sun.com/jsp/jstl/core" %>
<%@ taglib prefix="fmt" uri="http://java.sun.com/jsp/jstl/fmt" %>
<!DOCTYPE html>
<html lang="vi">
<head>
    <meta charset="utf-8"/>
    <meta content="width=device-width, initial-scale=1.0" name="viewport"/>
    <title>Thanh toán - Fruitables</title>

    <link rel="stylesheet" href="${pageContext.request.contextPath}/assets/web/css/style.css">
    <script src="https://cdn.tailwindcss.com?plugins=forms,container-queries"></script>
    <script src="${pageContext.request.contextPath}/assets/web/js/tailwind-config.js"></script>
</head>

<body class="bg-surface-container bg-pattern min-h-screen flex flex-col antialiased">
<jsp:include page="/WEB-INF/views/components/navbar.jsp" />

<main class="flex-grow py-10 md:py-12">
    <div class="px-margin-mobile md:px-margin-desktop max-w-container-max-width mx-auto">
        <div class="flex items-center justify-between mb-8 pb-4 border-b border-surface-variant">
            <h1 class="font-headline-md text-2xl md:text-3xl text-on-surface font-extrabold flex items-center gap-3">
                <span class="material-symbols-outlined text-primary text-3xl">fact_check</span> Chi tiết thanh toán
            </h1>
            <a href="${pageContext.request.contextPath}/cart" class="text-on-surface-variant hover:text-primary transition-colors text-sm font-label-bold flex items-center gap-1">
                <span class="material-symbols-outlined text-base">arrow_back</span> Quay lại Giỏ hàng
            </a>
        </div>

        <!-- Banner mời đăng nhập đối với Khách vãng lai -->
        <c:if test="${empty sessionScope.USERMODEL}">
            <div class="mb-8 bg-primary/10 border border-primary/30 p-4 rounded-2xl flex flex-col md:flex-row items-center justify-between gap-4 shadow-sm">
                <div class="flex items-center gap-3">
                    <div class="w-10 h-10 bg-primary rounded-xl flex items-center justify-center text-white flex-shrink-0">
                        <span class="material-symbols-outlined">redeem</span>
                    </div>
                    <div>
                        <h4 class="font-label-bold text-on-surface text-base">Bạn là khách hàng mới?</h4>
                        <p class="font-body-md text-on-surface-variant text-xs">Đăng nhập tài khoản giúp bạn lưu lịch sử đơn hàng, dùng Voucher giảm giá và tích điểm nhận ưu đãi.</p>
                    </div>
                </div>
                <a href="${pageContext.request.contextPath}/login" class="whitespace-nowrap px-5 py-2 bg-primary text-white font-label-bold rounded-full hover:bg-primary-container transition-colors shadow-sm text-xs">
                    Đăng nhập ngay
                </a>
            </div>
        </c:if>

        <!-- Thông báo lỗi từ Server khi đặt hàng thiếu thông tin -->
        <c:if test="${not empty sessionScope.checkoutError}">
            <div class="mb-6 bg-red-50 border border-red-200 text-red-800 px-5 py-4 rounded-2xl flex items-center gap-3 shadow-sm">
                <span class="material-symbols-outlined text-red-600 text-2xl flex-shrink-0">error</span>
                <span class="text-sm font-bold"><c:out value="${sessionScope.checkoutError}"/></span>
            </div>
            <c:remove var="checkoutError" scope="session"/>
        </c:if>

        <!-- Cảnh báo validate Client-side -->
        <div id="checkoutValidationAlert" class="hidden mb-6 bg-red-50 border border-red-200 text-red-800 px-5 py-4 rounded-2xl flex items-center gap-3 shadow-sm">
            <span class="material-symbols-outlined text-red-600 text-2xl flex-shrink-0">warning</span>
            <span id="checkoutValidationText" class="text-sm font-bold"></span>
        </div>

        <form id="checkoutForm" action="${pageContext.request.contextPath}/checkout" method="POST" class="flex flex-col lg:flex-row gap-8 items-start" novalidate>
            <!-- Hidden inputs lưu thông tin vận chuyển & địa chỉ gửi về Server -->
            <input type="hidden" name="shippingFee" id="inputShippingFee" value="0">
            <input type="hidden" name="distanceKm" id="inputDistanceKm" value="0">
            <input type="hidden" name="shippingDiscount" id="inputShippingDiscount" value="0">
            <input type="hidden" name="savedAddressId" id="inputSavedAddressId" value="">
            <input type="hidden" name="provinceName" id="inputProvinceName" value="">
            <input type="hidden" name="districtName" id="inputDistrictName" value="">
            <input type="hidden" name="wardName" id="inputWardName" value="">

            <!-- CỘT TRÁI: Form điền thông tin khách hàng -->
            <div class="w-full lg:w-2/3 space-y-6">
                <div class="bg-surface-container-lowest p-6 md:p-8 rounded-2xl shadow-sm border border-outline-variant">
                    <h2 class="font-headline-md text-lg text-on-surface mb-6 border-b border-surface-variant pb-3 font-bold flex items-center justify-between">
                        <span>1. Thông tin giao nhận hàng</span>
                        <span class="text-xs font-normal text-on-surface-variant flex items-center gap-1">
                            <span class="material-symbols-outlined text-sm text-primary">store</span> Kho gửi: Fruitables Nam Từ Liêm, HN
                        </span>
                    </h2>

                    <!-- SỔ ĐỊA CHỈ ĐÃ LƯU (Dành cho thành viên đã đăng nhập) -->
                    <c:if test="${not empty savedAddresses}">
                        <div class="mb-5 p-4 rounded-xl bg-primary/5 border border-primary/20 shadow-xs">
                            <div class="flex items-center justify-between mb-2">
                                <label class="font-label-bold text-xs text-on-surface flex items-center gap-1.5 text-primary font-bold">
                                    <span class="material-symbols-outlined text-base">bookmarks</span>
                                    Sổ địa chỉ đã đặt của bạn (Tự động lưu &amp; điền):
                                </label>
                                <button type="button" id="btnNewAddress" class="text-xs text-primary font-bold hover:underline flex items-center gap-1">
                                    <span class="material-symbols-outlined text-sm">add_circle</span> Nhập địa chỉ mới
                                </button>
                            </div>
                            <select id="savedAddressSelect" class="w-full px-3 py-2.5 rounded-xl border border-outline-variant focus:border-primary outline-none bg-surface-container-lowest text-on-surface text-xs font-medium cursor-pointer shadow-xs">
                                <option value="">-- Bấm chọn địa chỉ nhận hàng quen thuộc --</option>
                                <c:forEach var="addr" items="${savedAddresses}" varStatus="loop">
                                    <option value="${addr.id}"
                                            data-recipient="${addr.recipientName}"
                                            data-phone="${addr.phone}"
                                            data-province="${addr.province}"
                                            data-district="${addr.district}"
                                            data-ward="${addr.ward}"
                                            data-street="${addr.streetAddress}"
                                            data-full="${addr.fullAddress}"
                                            ${(addr.isDefault || loop.first) ? 'selected' : ''}>
                                        ${addr.isDefault ? '⭐ [Mặc định] ' : '📍 '}${addr.recipientName} - ${addr.phone} (${addr.fullAddress})
                                    </option>
                                </c:forEach>
                            </select>
                        </div>
                    </c:if>

                    <div class="grid grid-cols-1 md:grid-cols-2 gap-5 mb-5">
                        <div>
                            <label class="block font-label-bold text-sm text-on-surface mb-1.5">Họ và tên người nhận <span class="text-error">*</span></label>
                            <input type="text" id="fullName" name="fullName" required value="${sessionScope.USERMODEL != null ? sessionScope.USERMODEL.fullName : ''}"
                                   class="w-full px-4 py-2.5 rounded-xl border border-outline-variant focus:border-primary outline-none bg-surface-container-lowest text-on-surface text-sm">
                        </div>
                        <div>
                            <label class="block font-label-bold text-sm text-on-surface mb-1.5">Số điện thoại liên hệ <span class="text-error">*</span></label>
                            <input type="tel" id="phone" name="phone" required value="${sessionScope.USERMODEL != null ? sessionScope.USERMODEL.phone : ''}"
                                   placeholder="VD: 0988888888"
                                   class="w-full px-4 py-2.5 rounded-xl border border-outline-variant focus:border-primary outline-none bg-surface-container-lowest text-on-surface text-sm">
                        </div>
                    </div>

                    <div class="mb-5">
                        <label class="block font-label-bold text-sm text-on-surface mb-1.5">
                            Địa chỉ Email <span class="text-xs font-normal text-on-surface-variant">(Thành viên nhận thông báo giao hàng qua Gmail; Khách vãng lai có thể để trống)</span>
                        </label>
                        <c:choose>
                            <c:when test="${not empty sessionScope.USERMODEL}">
                                <input type="email" name="email" readonly value="${sessionScope.USERMODEL.email}"
                                       class="w-full px-4 py-2.5 rounded-xl border border-outline-variant bg-surface-container-low text-on-surface-variant cursor-not-allowed text-sm">
                            </c:when>
                            <c:otherwise>
                                <input type="email" name="email" placeholder="example@email.com (Không bắt buộc với khách vãng lai)"
                                       class="w-full px-4 py-2.5 rounded-xl border border-outline-variant focus:border-primary outline-none bg-surface-container-lowest text-on-surface text-sm">
                            </c:otherwise>
                        </c:choose>
                    </div>

                    <div class="mb-2">
                        <label class="block font-label-bold text-sm text-on-surface mb-1.5">Địa chỉ giao hàng chi tiết <span class="text-error">*</span></label>

                        <div class="grid grid-cols-1 md:grid-cols-3 gap-3 mb-3">
                            <select id="province" class="w-full px-3 py-2.5 rounded-xl border border-outline-variant focus:border-primary outline-none bg-surface-container-lowest text-on-surface text-xs">
                                <option value="">-- Chọn Tỉnh/Thành --</option>
                            </select>
                            <select id="district" class="w-full px-3 py-2.5 rounded-xl border border-outline-variant focus:border-primary outline-none bg-surface-container-lowest text-on-surface text-xs" disabled>
                                <option value="">-- Chọn Quận/Huyện --</option>
                            </select>
                            <select id="ward" class="w-full px-3 py-2.5 rounded-xl border border-outline-variant focus:border-primary outline-none bg-surface-container-lowest text-on-surface text-xs" disabled>
                                <option value="">-- Chọn Phường/Xã --</option>
                            </select>
                        </div>

                        <input type="text" id="street" name="street" placeholder="Số nhà, tên ngõ, tên đường (Bắt buộc)..." class="w-full px-4 py-2.5 rounded-xl border border-outline-variant focus:border-primary outline-none bg-surface-container-lowest text-on-surface text-sm mb-2">
                        <input type="hidden" name="address" id="fullAddress" value="">

                        <c:if test="${not empty sessionScope.USERMODEL}">
                            <div class="mt-2 flex items-center gap-2">
                                <input type="checkbox" name="saveAddress" id="saveAddress" value="1" class="w-4 h-4 text-primary focus:ring-primary border-outline-variant rounded">
                                <label for="saveAddress" class="text-xs text-on-surface-variant cursor-pointer select-none">
                                    Lưu địa chỉ này vào sổ địa chỉ để sử dụng cho các lần mua tiếp theo
                                </label>
                            </div>
                        </c:if>
                    </div>

                    <!-- LIVE SHIPPING ESTIMATION BADGE -->
                    <div id="shippingInfoCard" class="mt-5 p-4 rounded-2xl bg-gradient-to-r from-primary/5 via-primary/10 to-primary/5 border border-primary/20 space-y-3 transition-all">
                        <div class="flex items-center justify-between flex-wrap gap-2">
                            <div class="flex items-center gap-2 text-primary font-label-bold text-sm">
                                <span class="material-symbols-outlined text-xl animate-pulse">local_shipping</span>
                                <span>Tính cước vận chuyển tự động theo khoảng cách</span>
                            </div>
                            <span id="shippingBadgeTag" class="px-2.5 py-0.5 rounded-full text-[11px] font-bold bg-primary text-white shadow-xs">
                                Đang tính toán...
                            </span>
                        </div>

                        <div class="grid grid-cols-2 sm:grid-cols-4 gap-2 text-xs">
                            <div class="p-2.5 bg-surface-container-lowest rounded-xl border border-surface-variant shadow-xs">
                                <span class="text-on-surface-variant block text-[10px]">Kho xuất hàng</span>
                                <span class="font-semibold text-on-surface line-clamp-1" title="Kho Trịnh Văn Bô, Nam Từ Liêm, HN">Fruitables Hà Nội</span>
                            </div>
                            <div class="p-2.5 bg-surface-container-lowest rounded-xl border border-surface-variant shadow-xs">
                                <span class="text-on-surface-variant block text-[10px]">Khoảng cách</span>
                                <span class="font-bold text-primary text-sm" id="shippingDistanceDisplay">-- km</span>
                            </div>
                            <div class="p-2.5 bg-surface-container-lowest rounded-xl border border-surface-variant shadow-xs">
                                <span class="text-on-surface-variant block text-[10px]">Khối lượng kiện</span>
                                <span class="font-bold text-on-surface text-sm" id="shippingWeightDisplay">-- kg</span>
                            </div>
                            <div class="p-2.5 bg-surface-container-lowest rounded-xl border border-surface-variant shadow-xs">
                                <span class="text-on-surface-variant block text-[10px]">Cước vận chuyển</span>
                                <span class="font-bold text-primary text-sm" id="shippingFeeDisplay">-- ₫</span>
                            </div>
                        </div>

                        <div class="text-[11px] text-on-surface-variant flex items-center gap-1.5 pt-0.5">
                            <span class="material-symbols-outlined text-sm text-primary">info</span>
                            <span id="shippingNoteText">Đang tải khoảng cách và bảng cước vận chuyển hoa quả tươi...</span>
                        </div>
                    </div>

                    <!-- CHỌN KHUNG GIỜ GIAO HÀNG & BẢO QUẢN HOA QUẢ TƯƠI 4°C -->
                    <div class="mt-5 p-4 rounded-2xl bg-surface-container/60 border border-outline-variant space-y-3">
                        <div class="flex items-center justify-between">
                            <label class="font-label-bold text-sm text-on-surface flex items-center gap-1.5 text-primary">
                                <span class="material-symbols-outlined text-lg">alarm_on</span>
                                Khung giờ nhận hàng mong muốn:
                            </label>
                            <span class="text-[11px] text-emerald-600 font-semibold flex items-center gap-1">
                                <span class="material-symbols-outlined text-xs">ac_unit</span> Đóng thùng ướp lạnh 4°C
                            </span>
                        </div>

                        <div class="grid grid-cols-1 sm:grid-cols-2 gap-3">
                            <div>
                                <label class="block text-xs text-on-surface-variant mb-1 font-medium">Khung giờ giao:</label>
                                <select name="deliverySlot" id="deliverySlot" class="w-full px-3 py-2 rounded-xl border border-outline-variant focus:border-primary outline-none bg-surface-container-lowest text-on-surface text-xs font-medium">
                                    <option value="FAST_1_2H" selected>⚡ Hỏa tốc 1 - 2 giờ (Thùng giữ nhiệt lạnh 4°C)</option>
                                    <option value="SLOT_MORNING">🌅 Buổi Sáng (08:30 - 11:30)</option>
                                    <option value="SLOT_AFTERNOON">☀️ Buổi Chiều (14:00 - 17:00)</option>
                                    <option value="SLOT_EVENING">🌙 Buổi Tối (18:30 - 20:30)</option>
                                </select>
                            </div>
                            <div>
                                <label class="block text-xs text-on-surface-variant mb-1 font-medium">Ngày nhận hàng:</label>
                                <input type="date" name="deliveryDate" id="deliveryDate" class="w-full px-3 py-2 rounded-xl border border-outline-variant focus:border-primary outline-none bg-surface-container-lowest text-on-surface text-xs font-medium">
                            </div>
                        </div>
                    </div>

                    <div class="mt-4">
                        <label class="block font-label-bold text-sm text-on-surface mb-1.5">Ghi chú đơn hàng (Tùy chọn)</label>
                        <textarea name="notes" rows="2" placeholder="Ví dụ: Giao giờ hành chính, chọn quả ngọt mọng nước, đóng gói hộp quà..."
                                  class="w-full px-4 py-2.5 rounded-xl border border-outline-variant focus:border-primary outline-none bg-surface-container-lowest text-on-surface text-sm"></textarea>
                    </div>
                </div>

                <!-- PHƯƠNG THỨC THANH TOÁN -->
                <div class="bg-surface-container-lowest p-6 md:p-8 rounded-2xl shadow-sm border border-outline-variant">
                    <h2 class="font-headline-md text-lg text-on-surface mb-6 border-b border-surface-variant pb-3 font-bold">2. Phương thức thanh toán</h2>
                    <div class="space-y-3">
                        <label class="flex items-center p-4 border border-outline-variant rounded-xl cursor-pointer hover:bg-surface-container transition-colors">
                            <input type="radio" name="paymentMethod" value="COD" checked class="w-4 h-4 text-primary focus:ring-primary border-outline-variant">
                            <span class="ml-3 font-label-bold text-on-surface text-sm flex items-center gap-2">
                                <span class="material-symbols-outlined text-primary">local_shipping</span> Thanh toán tiền mặt khi nhận hàng (COD)
                            </span>
                        </label>

                        <label class="flex items-center p-4 border border-outline-variant rounded-xl cursor-pointer hover:bg-surface-container transition-colors">
                            <input type="radio" name="paymentMethod" value="VNPAY" class="w-4 h-4 text-primary focus:ring-primary border-outline-variant">
                            <span class="ml-3 font-label-bold text-on-surface text-sm flex items-center gap-2">
                                <span class="material-symbols-outlined text-primary">qr_code_scanner</span> Quét mã VNPAY-QR (Hỗ trợ tất cả ngân hàng)
                            </span>
                        </label>

                        <label class="flex items-center p-4 border border-outline-variant rounded-xl cursor-pointer hover:bg-surface-container transition-colors">
                            <input type="radio" name="paymentMethod" value="MOMO" class="w-4 h-4 text-primary focus:ring-primary border-outline-variant">
                            <span class="ml-3 font-label-bold text-on-surface text-sm flex items-center gap-2">
                                <span class="material-symbols-outlined text-[#a50064]">account_balance_wallet</span> Thanh toán trực tuyến qua Ví MoMo
                            </span>
                        </label>
                    </div>
                </div>
            </div>

            <!-- CỘT PHẢI: Box Tóm tắt đơn hàng & Xác nhận -->
            <div class="w-full lg:w-1/3 flex flex-col gap-6 sticky top-28">
                <div class="bg-surface-container-lowest p-6 rounded-2xl shadow-sm border border-outline-variant">
                    <h3 class="font-headline-md text-lg text-on-surface border-b border-surface-variant pb-3 mb-4 font-bold">Đơn hàng của bạn</h3>

                    <div class="space-y-3 mb-5 border-b border-surface-variant pb-4 max-h-64 overflow-y-auto">
                        <c:set var="totalAmount" value="0"/>
                        <c:set var="totalTaxValue" value="0"/>

                        <c:forEach var="item" items="${sessionScope.CART.values()}">
                            <c:set var="totalAmount" value="${totalAmount + item.subTotal}"/>
                            <c:set var="totalTaxValue" value="${totalTaxValue + (item.taxAmount != null ? item.taxAmount : 0)}"/>

                            <div class="flex justify-between items-center text-xs">
                                <div class="flex items-center gap-2.5">
                                    <div class="relative w-11 h-11 rounded-lg border border-outline-variant overflow-hidden flex-shrink-0">
                                        <img src="${not empty item.imageUrl ? item.imageUrl : pageContext.request.contextPath.concat('/assets/uploads/no-image.svg')}" onerror="this.onerror=null;this.src='${pageContext.request.contextPath}/assets/uploads/no-image.svg';" class="w-full h-full object-cover">
                                        <span class="absolute -top-1 -right-1 bg-surface-variant text-on-surface-variant text-[9px] w-4 h-4 flex items-center justify-center rounded-full font-bold">
                                            <c:out value="${item.quantity}"/>
                                        </span>
                                    </div>
                                    <div class="flex flex-col">
                                        <span class="font-medium text-on-surface line-clamp-1 max-w-[165px]"><c:out value="${item.name}"/></span>
                                        <c:if test="${not empty item.origin}">
                                            <span class="text-[10px] text-emerald-700 font-medium line-clamp-1 max-w-[175px]">
                                                📍 <c:out value="${item.origin}"/><c:if test="${not empty item.certification}"> • <c:out value="${item.certification}"/></c:if>
                                            </span>
                                        </c:if>
                                        <span class="text-[10px] text-on-surface-variant">
                                            <c:if test="${item.storageType == 'COLD_CHAIN'}">❄️ Ướp lạnh</c:if>
                                            <c:if test="${item.storageType == 'FRAGILE_GIFT'}">🎁 Hộp quà</c:if>
                                            <c:if test="${item.isFreeShipping}">⚡ Freeship</c:if>
                                        </span>
                                    </div>
                                </div>
                                <span class="font-label-bold text-on-surface whitespace-nowrap">
                                    <fmt:formatNumber value="${item.subTotal}" type="number" groupingUsed="true"/> ₫
                                </span>
                            </div>
                        </c:forEach>
                    </div>

                    <!-- KHỐI TÍNH TOÁN TIỀN HÀNG, THUẾ, GIẢM GIÁ & PHÍ SHIP -->
                    <c:set var="discount" value="${sessionScope.DISCOUNT_AMOUNT != null ? sessionScope.DISCOUNT_AMOUNT : 0}"/>
                    <c:set var="isFreeshipCoupon" value="${sessionScope.APPLIED_COUPON_TYPE == 'FREESHIP'}"/>
                    <c:set var="merchDiscount" value="${isFreeshipCoupon ? 0 : discount}"/>
                    <c:set var="initialGrandTotal" value="${(totalAmount + totalTaxValue - merchDiscount) > 0 ? (totalAmount + totalTaxValue - merchDiscount) : 0}"/>

                    <div class="space-y-2.5 text-xs text-on-surface-variant mb-4 border-b border-surface-variant pb-4">
                        <div class="flex justify-between items-center">
                            <span>Tạm tính hàng hóa</span>
                            <span class="font-semibold text-on-surface" id="summarySubTotal" data-value="${totalAmount}">
                                <fmt:formatNumber value="${totalAmount}" type="number" groupingUsed="true"/> ₫
                            </span>
                        </div>

                        <div class="flex justify-between items-center text-error">
                            <span>Thuế VAT tính thêm</span>
                            <span class="font-semibold" id="summaryTax" data-value="${totalTaxValue}">
                                + <fmt:formatNumber value="${totalTaxValue}" type="number" groupingUsed="true"/> ₫
                            </span>
                        </div>

                        <!-- HIỂN THỊ TIỀN ĐÃ TRỪ TỪ MÃ GIẢM GIÁ HÀNG HÓA (NẾU CÓ - KHÔNG PHẢI FREESHIP) -->
                        <c:if test="${not isFreeshipCoupon && discount > 0}">
                            <div class="flex justify-between items-center text-emerald-600 font-semibold">
                                <span class="flex items-center gap-1">
                                    <span class="material-symbols-outlined text-xs">sell</span> Mã giảm giá (${sessionScope.APPLIED_COUPON_CODE})
                                </span>
                                <span>- <fmt:formatNumber value="${discount}" type="number" groupingUsed="true"/> ₫</span>
                            </div>
                        </c:if>

                        <div class="flex justify-between items-center">
                            <span class="flex items-center gap-1">
                                <span>Phí vận chuyển</span>
                                <span id="summaryDistanceLabel" class="text-[10px] text-on-surface-variant"></span>
                            </span>
                            <span class="font-semibold text-on-surface" id="summaryRawShippingFee">0 ₫</span>
                        </div>

                        <!-- Giảm giá phí ship (Freeship coupon hoặc tự động) -->
                        <div id="rowShippingDiscount" class="flex justify-between items-center text-emerald-600 font-semibold hidden">
                            <span class="flex items-center gap-1">
                                <span class="material-symbols-outlined text-xs">local_shipping</span> Giảm phí ship
                                <c:if test="${isFreeshipCoupon}">(${sessionScope.APPLIED_COUPON_CODE})</c:if>
                            </span>
                            <span id="summaryShippingDiscount">- 0 ₫</span>
                        </div>

                        <!-- Giảm giá từ Dùng Điểm Tích Lũy Thành Viên -->
                        <div id="rowPointsDiscount" class="flex justify-between items-center text-amber-600 font-semibold hidden">
                            <span class="flex items-center gap-1">
                                <span class="material-symbols-outlined text-xs">stars</span> Dùng điểm tích lũy
                            </span>
                            <span id="summaryPointsDiscount">- 0 ₫</span>
                        </div>
                    </div>

                    <!-- THẺ THÀNH VIÊN & DÙNG ĐIỂM TÍCH LŨY -->
                    <c:if test="${not empty sessionScope.USERMODEL}">
                        <div class="mb-5 p-3.5 rounded-xl bg-amber-500/10 border border-amber-500/20 space-y-2">
                            <div class="flex items-center justify-between">
                                <span class="text-xs font-bold text-amber-800 flex items-center gap-1">
                                    <span class="material-symbols-outlined text-base">military_tech</span>
                                    Hạng thành viên:
                                </span>
                                <span class="px-2 py-0.5 rounded-full text-[10px] font-extrabold text-white" style="background-color: ${sessionScope.USERMODEL.vipTierColor}">
                                    ${sessionScope.USERMODEL.vipTier}
                                </span>
                            </div>
                            <div class="text-[11px] text-amber-900/80 flex items-center justify-between">
                                <span>Điểm khả dụng:</span>
                                <span class="font-bold text-amber-700 font-price-tag text-xs">${sessionScope.USERMODEL.points} điểm (~<fmt:formatNumber value="${sessionScope.USERMODEL.points * 100}" type="number" groupingUsed="true"/>₫)</span>
                            </div>
                            <c:if test="${sessionScope.USERMODEL.points > 0}">
                                <label class="flex items-center gap-2 pt-1 border-t border-amber-500/20 cursor-pointer select-none">
                                    <input type="checkbox" name="usePoints" id="usePointsCheckbox" value="1" class="w-4 h-4 text-amber-600 focus:ring-amber-500 rounded">
                                    <span class="text-xs font-semibold text-amber-950">Dùng điểm để trừ tiền đơn hàng này (1 điểm = 100₫)</span>
                                </label>
                            </c:if>
                        </div>
                    </c:if>

                    <!-- TỔNG TIỀN CUỐI CÙNG ĐÃ TRỪ GIẢM GIÁ VÀ CỘNG SHIP -->
                    <div class="flex justify-between items-center mb-6">
                        <span class="font-label-bold text-on-surface text-sm">Tổng thanh toán</span>
                        <span class="font-price-tag text-2xl text-primary font-extrabold" id="summaryGrandTotal">
                            <fmt:formatNumber value="${initialGrandTotal}" type="number" groupingUsed="true"/> ₫
                        </span>
                    </div>

                    <button type="submit" id="btnSubmitOrder" class="w-full flex items-center justify-center bg-primary text-white py-3.5 rounded-full font-label-bold text-base hover:bg-primary-container transition-all shadow-md hover:-translate-y-0.5">
                        Xác nhận đặt hàng
                    </button>
                </div>
            </div>
        </form>
    </div>
</main>

<jsp:include page="/WEB-INF/views/components/footer.jsp" />

<script src="https://cdnjs.cloudflare.com/ajax/libs/axios/1.6.2/axios.min.js"></script>
<script>
    document.addEventListener('DOMContentLoaded', function() {
        const provinceSelect = document.getElementById('province');
        const districtSelect = document.getElementById('district');
        const wardSelect = document.getElementById('ward');
        const streetInput = document.getElementById('street');
        const fullAddressInput = document.getElementById('fullAddress');
        const fullNameInput = document.getElementById('fullName');
        const phoneInput = document.getElementById('phone');
        const savedAddressSelect = document.getElementById('savedAddressSelect');
        const btnNewAddress = document.getElementById('btnNewAddress');

        const inputShippingFee = document.getElementById('inputShippingFee');
        const inputDistanceKm = document.getElementById('inputDistanceKm');
        const inputShippingDiscount = document.getElementById('inputShippingDiscount');
        const inputSavedAddressId = document.getElementById('inputSavedAddressId');
        const inputProvinceName = document.getElementById('inputProvinceName');
        const inputDistrictName = document.getElementById('inputDistrictName');
        const inputWardName = document.getElementById('inputWardName');
        const checkoutForm = document.getElementById('checkoutForm');
        const checkoutValidationAlert = document.getElementById('checkoutValidationAlert');
        const checkoutValidationText = document.getElementById('checkoutValidationText');

        const shippingDistanceDisplay = document.getElementById('shippingDistanceDisplay');
        const shippingWeightDisplay = document.getElementById('shippingWeightDisplay');
        const shippingFeeDisplay = document.getElementById('shippingFeeDisplay');
        const shippingBadgeTag = document.getElementById('shippingBadgeTag');
        const shippingNoteText = document.getElementById('shippingNoteText');

        const summarySubTotalEl = document.getElementById('summarySubTotal');
        const summaryTaxEl = document.getElementById('summaryTax');
        const summaryDistanceLabel = document.getElementById('summaryDistanceLabel');
        const summaryRawShippingFee = document.getElementById('summaryRawShippingFee');
        const rowShippingDiscount = document.getElementById('rowShippingDiscount');
        const summaryShippingDiscount = document.getElementById('summaryShippingDiscount');
        const summaryGrandTotal = document.getElementById('summaryGrandTotal');

        const baseMerchSubTotal = parseFloat(summarySubTotalEl?.getAttribute('data-value') || '0');
        const baseTax = parseFloat(summaryTaxEl?.getAttribute('data-value') || '0');
        const isFreeshipCoupon = ${isFreeshipCoupon ? 'true' : 'false'};
        const merchDiscount = parseFloat('${merchDiscount != null ? merchDiscount : 0}') || 0;

        let provincesData = [];
        let calcTimeout = null;

        function formatCurrency(num) {
            return new Intl.NumberFormat('vi-VN').format(Math.round(num)) + ' ₫';
        }

        // Tự động điền trước thông tin từ sổ địa chỉ đã lưu ngay lập tức
        if (savedAddressSelect && savedAddressSelect.value) {
            applySavedAddress(savedAddressSelect.options[savedAddressSelect.selectedIndex]);
        } else if (savedAddressSelect && savedAddressSelect.options.length > 1) {
            savedAddressSelect.selectedIndex = 1;
            applySavedAddress(savedAddressSelect.options[1]);
        }

        // Tải danh sách Tỉnh/Thành từ Open API
        axios.get('https://provinces.open-api.vn/api/?depth=3')
            .then(res => {
                provincesData = res.data;
                provincesData.forEach(p => provinceSelect.add(new Option(p.name, p.code)));

                provinceSelect.addEventListener('change', function() {
                    if (savedAddressSelect) savedAddressSelect.value = '';
                    if (inputSavedAddressId) inputSavedAddressId.value = '';
                    districtSelect.length = 1;
                    wardSelect.length = 1;
                    districtSelect.disabled = !this.value;
                    wardSelect.disabled = true;

                    const provCode = this.value;
                    const provObj = provincesData.find(p => p.code == provCode);
                    inputProvinceName.value = provObj ? provObj.name : '';
                    inputDistrictName.value = '';
                    inputWardName.value = '';

                    if (provObj && provObj.districts) {
                        provObj.districts.forEach(d => districtSelect.add(new Option(d.name, d.code)));
                    }
                    updateFullAddress();
                    scheduleShippingCalculation();
                });

                districtSelect.addEventListener('change', function() {
                    if (savedAddressSelect) savedAddressSelect.value = '';
                    if (inputSavedAddressId) inputSavedAddressId.value = '';
                    wardSelect.length = 1;
                    wardSelect.disabled = !this.value;

                    const provCode = provinceSelect.value;
                    const distCode = this.value;
                    const provObj = provincesData.find(p => p.code == provCode);
                    const distObj = provObj?.districts.find(d => d.code == distCode);
                    inputDistrictName.value = distObj ? distObj.name : '';
                    inputWardName.value = '';

                    if (distObj && distObj.wards) {
                        distObj.wards.forEach(w => wardSelect.add(new Option(w.name, w.code)));
                    }
                    updateFullAddress();
                    scheduleShippingCalculation();
                });

                wardSelect.addEventListener('change', function() {
                    if (savedAddressSelect) savedAddressSelect.value = '';
                    if (inputSavedAddressId) inputSavedAddressId.value = '';
                    const provCode = provinceSelect.value;
                    const distCode = districtSelect.value;
                    const wardCode = this.value;
                    const provObj = provincesData.find(p => p.code == provCode);
                    const distObj = provObj?.districts.find(d => d.code == distCode);
                    const wardObj = distObj?.wards.find(w => w.code == wardCode);
                    inputWardName.value = wardObj ? wardObj.name : '';

                    updateFullAddress();
                    scheduleShippingCalculation();
                });

                streetInput.addEventListener('input', function() {
                    if (savedAddressSelect && savedAddressSelect.value) {
                        savedAddressSelect.value = '';
                    }
                    if (inputSavedAddressId) inputSavedAddressId.value = '';
                    updateFullAddress();
                    scheduleShippingCalculation();
                });

                // Kiểm tra xem có default saved address không
                if (savedAddressSelect && savedAddressSelect.value) {
                    applySavedAddress(savedAddressSelect.options[savedAddressSelect.selectedIndex]);
                } else {
                    requestShippingCalculation();
                }
            })
            .catch(err => {
                console.warn('Lỗi tải danh mục Tỉnh Thành từ CDN:', err);
                streetInput.addEventListener('input', function() {
                    if (savedAddressSelect && savedAddressSelect.value) {
                        savedAddressSelect.value = '';
                    }
                    if (inputSavedAddressId) inputSavedAddressId.value = '';
                    fullAddressInput.value = streetInput.value.trim();
                    scheduleShippingCalculation();
                });
                if (savedAddressSelect && savedAddressSelect.value) {
                    applySavedAddress(savedAddressSelect.options[savedAddressSelect.selectedIndex]);
                } else {
                    requestShippingCalculation();
                }
            });

        // Xử lý khi chọn từ sổ địa chỉ đã lưu
        if (savedAddressSelect) {
            savedAddressSelect.addEventListener('change', function() {
                if (this.value) {
                    const opt = this.options[this.selectedIndex];
                    applySavedAddress(opt);
                } else {
                    if (inputSavedAddressId) inputSavedAddressId.value = '';
                    fullAddressInput.value = '';
                    inputProvinceName.value = '';
                    inputDistrictName.value = '';
                    inputWardName.value = '';
                    streetInput.value = '';
                    requestShippingCalculation();
                }
            });
        }

        if (btnNewAddress) {
            btnNewAddress.addEventListener('click', function() {
                if (savedAddressSelect) savedAddressSelect.value = '';
                if (inputSavedAddressId) inputSavedAddressId.value = '';
                provinceSelect.value = '';
                districtSelect.length = 1;
                districtSelect.disabled = true;
                wardSelect.length = 1;
                wardSelect.disabled = true;
                streetInput.value = '';
                fullAddressInput.value = '';
                inputProvinceName.value = '';
                inputDistrictName.value = '';
                inputWardName.value = '';
                requestShippingCalculation();
            });
        }

        function applySavedAddress(opt) {
            const recipient = opt.getAttribute('data-recipient');
            const phone = opt.getAttribute('data-phone');
            const province = opt.getAttribute('data-province');
            const district = opt.getAttribute('data-district');
            const ward = opt.getAttribute('data-ward');
            const street = opt.getAttribute('data-street');
            const full = opt.getAttribute('data-full');

            if (inputSavedAddressId) inputSavedAddressId.value = opt.value || '';
            if (recipient && fullNameInput) fullNameInput.value = recipient;
            if (phone && phoneInput) phoneInput.value = phone;
            if (full && fullAddressInput) fullAddressInput.value = full;
            if (street && streetInput) streetInput.value = street;

            inputProvinceName.value = province || '';
            inputDistrictName.value = district || '';
            inputWardName.value = ward || '';

            requestShippingCalculation(opt.value, province, district, ward, street);
        }

        function updateFullAddress() {
            const provinceName = provinceSelect.options[provinceSelect.selectedIndex]?.text || '';
            const districtName = districtSelect.options[districtSelect.selectedIndex]?.text || '';
            const wardName = wardSelect.options[wardSelect.selectedIndex]?.text || '';
            const street = streetInput.value.trim();

            inputProvinceName.value = provinceSelect.value ? provinceName : '';
            inputDistrictName.value = districtSelect.value ? districtName : '';
            inputWardName.value = wardSelect.value ? wardName : '';

            let finalAddress = [];
            if (street) finalAddress.push(street);
            if (wardSelect.value) finalAddress.push(wardName);
            if (districtSelect.value) finalAddress.push(districtName);
            if (provinceSelect.value) finalAddress.push(provinceName);

            fullAddressInput.value = finalAddress.join(', ');
        }

        function scheduleShippingCalculation() {
            if (calcTimeout) clearTimeout(calcTimeout);
            calcTimeout = setTimeout(() => {
                requestShippingCalculation();
            }, 350);
        }

        function requestShippingCalculation(addressId, province, district, ward, street) {
            const pName = province || inputProvinceName.value || '';
            const dName = district || inputDistrictName.value || '';
            const wName = ward || inputWardName.value || '';
            const sName = street || streetInput.value.trim() || '';
            const fAddr = fullAddressInput.value.trim() || '';
            const addrId = addressId || (savedAddressSelect ? savedAddressSelect.value : '');

            const params = new URLSearchParams();
            if (addrId) params.append('addressId', addrId);
            if (pName) params.append('province', pName);
            if (dName) params.append('district', dName);
            if (wName) params.append('ward', wName);
            if (sName) params.append('street', sName);
            if (fAddr) params.append('fullAddress', fAddr);

            shippingBadgeTag.innerText = 'Đang tính toán...';
            shippingBadgeTag.className = 'px-2.5 py-0.5 rounded-full text-[11px] font-bold bg-amber-500 text-white';

            fetch('${pageContext.request.contextPath}/api/calculate-shipping?' + params.toString())
                .then(res => res.json())
                .then(data => {
                    if (data.success) {
                        renderShippingResult(data);
                    } else {
                        console.warn(data.message);
                    }
                })
                .catch(err => {
                    console.error('Lỗi gọi API tính phí ship:', err);
                });
        }

        function renderShippingResult(data) {
            const weightKg = ((data.totalWeightGram || 0) / 1000).toFixed(1);
            shippingWeightDisplay.innerText = weightKg + ' kg';

            if (data.hasAddress === false) {
                inputShippingFee.value = 0;
                inputDistanceKm.value = 0;
                inputShippingDiscount.value = 0;
                shippingDistanceDisplay.innerText = '-- km';
                shippingFeeDisplay.innerText = '-- ₫';
                shippingBadgeTag.innerText = 'Chờ nhập địa chỉ';
                shippingBadgeTag.className = 'px-2.5 py-0.5 rounded-full text-[11px] font-bold bg-slate-500 text-white shadow-xs';
                shippingNoteText.innerText = data.note || 'Vui lòng chọn hoặc nhập địa chỉ giao hàng để tính cước chính xác.';
                summaryDistanceLabel.innerText = '(Chưa có địa chỉ)';
                summaryRawShippingFee.innerText = '-- ₫';
                rowShippingDiscount.classList.add('hidden');
                currentFinalShippingFee = 0;
                recalculateGrandTotal();
                return;
            }

            const dist = data.distanceKm || 0;
            const rawFee = data.rawShippingFee || 0;
            const shipDiscount = data.shippingDiscount || 0;
            const finalFee = data.finalShippingFee || 0;

            // Cập nhật Hidden Fields cho Form Submit
            inputShippingFee.value = rawFee;
            inputDistanceKm.value = dist;
            inputShippingDiscount.value = shipDiscount;

            // Cập nhật Card Ước tính vận chuyển
            shippingDistanceDisplay.innerText = dist + ' km';
            shippingFeeDisplay.innerText = finalFee === 0 ? 'Miễn phí' : formatCurrency(finalFee);

            if (finalFee === 0) {
                shippingBadgeTag.innerText = 'Freeship';
                shippingBadgeTag.className = 'px-2.5 py-0.5 rounded-full text-[11px] font-bold bg-emerald-600 text-white shadow-xs';
            } else if (dist <= 15) {
                shippingBadgeTag.innerText = 'Giao hỏa tốc 1-2h';
                shippingBadgeTag.className = 'px-2.5 py-0.5 rounded-full text-[11px] font-bold bg-primary text-white shadow-xs';
            } else if (dist <= 60) {
                shippingBadgeTag.innerText = 'Giao tiêu chuẩn';
                shippingBadgeTag.className = 'px-2.5 py-0.5 rounded-full text-[11px] font-bold bg-sky-600 text-white shadow-xs';
            } else {
                shippingBadgeTag.innerText = 'Liên tỉnh ướp lạnh';
                shippingBadgeTag.className = 'px-2.5 py-0.5 rounded-full text-[11px] font-bold bg-indigo-600 text-white shadow-xs';
            }

            if (data.note) {
                shippingNoteText.innerText = data.note;
            } else {
                shippingNoteText.innerText = 'Khoảng cách ~' + dist + 'km từ kho tổng Fruitables Nam Từ Liêm đến điểm giao.';
            }

            // Cập nhật Tóm tắt đơn hàng bên phải
            summaryDistanceLabel.innerText = '(' + dist + ' km)';
            summaryRawShippingFee.innerText = formatCurrency(rawFee);

            if (shipDiscount > 0) {
                rowShippingDiscount.classList.remove('hidden');
                summaryShippingDiscount.innerText = '- ' + formatCurrency(shipDiscount);
            } else {
                rowShippingDiscount.classList.add('hidden');
            }

            currentFinalShippingFee = finalFee;
            recalculateGrandTotal();
        }

        function showCheckoutError(msg, focusEl) {
            if (checkoutValidationText && checkoutValidationAlert) {
                checkoutValidationText.textContent = msg;
                checkoutValidationAlert.classList.remove('hidden');
                checkoutValidationAlert.scrollIntoView({ behavior: 'smooth', block: 'center' });
            } else {
                alert(msg);
            }
            if (focusEl) {
                focusEl.classList.add('border-error', 'ring-2', 'ring-error/20');
                focusEl.focus();
            }
        }

        function clearValidationHighlights() {
            if (checkoutValidationAlert) checkoutValidationAlert.classList.add('hidden');
            [fullNameInput, phoneInput, provinceSelect, districtSelect, wardSelect, streetInput].forEach(el => {
                if (el) el.classList.remove('border-error', 'ring-2', 'ring-error/20');
            });
        }

        if (checkoutForm) {
            checkoutForm.addEventListener('submit', function(e) {
                clearValidationHighlights();

                const nameVal = fullNameInput ? fullNameInput.value.trim() : '';
                if (nameVal.length < 2) {
                    e.preventDefault();
                    showCheckoutError('Vui lòng nhập họ và tên người nhận hàng!', fullNameInput);
                    return;
                }

                const phoneVal = phoneInput ? phoneInput.value.replace(/[^0-9]/g, '') : '';
                if (phoneVal.length < 9 || phoneVal.length > 12) {
                    e.preventDefault();
                    showCheckoutError('Vui lòng nhập số điện thoại liên hệ hợp lệ (9 - 12 chữ số)!', phoneInput);
                    return;
                }

                const hasSavedAddr = savedAddressSelect && savedAddressSelect.value;
                if (hasSavedAddr && fullAddressInput.value.trim().length >= 5) {
                    return;
                }

                const provincesLoaded = provinceSelect && provinceSelect.options.length > 1;
                if (provincesLoaded) {
                    if (!provinceSelect.value) {
                        e.preventDefault();
                        showCheckoutError('Vui lòng chọn Tỉnh/Thành phố giao hàng!', provinceSelect);
                        return;
                    }
                    if (!districtSelect.value) {
                        e.preventDefault();
                        showCheckoutError('Vui lòng chọn Quận/Huyện giao hàng!', districtSelect);
                        return;
                    }
                    if (wardSelect.options.length > 1 && !wardSelect.value) {
                        e.preventDefault();
                        showCheckoutError('Vui lòng chọn Phường/Xã giao hàng!', wardSelect);
                        return;
                    }
                    if (!streetInput.value.trim() || streetInput.value.trim().length < 3) {
                        e.preventDefault();
                        showCheckoutError('Vui lòng nhập số nhà, tên đường cụ thể!', streetInput);
                        return;
                    }
                    updateFullAddress();
                } else {
                    const manualAddr = streetInput.value.trim();
                    if (manualAddr.length < 10) {
                        e.preventDefault();
                        showCheckoutError('Vui lòng nhập đầy đủ địa chỉ giao hàng (số nhà, đường, quận/huyện, tỉnh/thành)!', streetInput);
                        return;
                    }
                    fullAddressInput.value = manualAddr;
                }
            });
        }

        const usePointsCheckbox = document.getElementById('usePointsCheckbox');
        const rowPointsDiscount = document.getElementById('rowPointsDiscount');
        const summaryPointsDiscount = document.getElementById('summaryPointsDiscount');
        let currentFinalShippingFee = 0;

        function recalculateGrandTotal() {
            let total = Math.max(0, (baseMerchSubTotal + baseTax - merchDiscount + currentFinalShippingFee));
            if (usePointsCheckbox && usePointsCheckbox.checked) {
                const userPoints = ${sessionScope.USERMODEL != null && sessionScope.USERMODEL.points != null ? sessionScope.USERMODEL.points : 0};
                const maxPointsMoney = userPoints * 100;
                const pointsDiscount = Math.min(total, maxPointsMoney);
                total = Math.max(0, total - pointsDiscount);
                if (rowPointsDiscount) rowPointsDiscount.classList.remove('hidden');
                if (summaryPointsDiscount) summaryPointsDiscount.innerText = '- ' + formatCurrency(pointsDiscount);
            } else {
                if (rowPointsDiscount) rowPointsDiscount.classList.add('hidden');
            }
            summaryGrandTotal.innerText = formatCurrency(total);
        }

        if (usePointsCheckbox) {
            usePointsCheckbox.addEventListener('change', recalculateGrandTotal);
        }

        // Set min date và giá trị mặc định cho ngày nhận hàng
        const deliveryDateInput = document.getElementById('deliveryDate');
        if (deliveryDateInput) {
            const todayStr = new Date().toISOString().split('T')[0];
            deliveryDateInput.min = todayStr;
            deliveryDateInput.value = todayStr;
        }
    });
</script>
</body>
</html>