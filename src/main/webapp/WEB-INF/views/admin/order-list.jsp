<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib prefix="c" uri="http://java.sun.com/jsp/jstl/core" %>
<%@ taglib prefix="fmt" uri="http://java.sun.com/jsp/jstl/fmt" %>
<!DOCTYPE html>
<html class="light" lang="vi">
<head>
  <meta charset="utf-8"/>
  <meta content="width=device-width, initial-scale=1.0" name="viewport"/>
  <title>Quản lý Đơn hàng - Fruitables Admin</title>
  <link rel="stylesheet" href="${pageContext.request.contextPath}/assets/web/css/style.css">
  <script src="https://cdn.tailwindcss.com?plugins=forms,container-queries"></script>
  <script src="${pageContext.request.contextPath}/assets/web/js/tailwind-config.js"></script>
</head>
<body class="bg-background text-on-surface font-body-md flex h-screen overflow-hidden">

<!-- SIDEBAR CHUẨN ĐỒNG BỘ -->
<jsp:include page="/WEB-INF/views/components/admin-sidebar.jsp" />


<main class="flex-1 flex flex-col h-screen overflow-hidden">
  <header class="h-20 bg-surface flex items-center justify-between px-6 shadow-sm z-10 flex-shrink-0 border-b border-surface-variant">
    <div class="flex items-center flex-1 justify-end">
      <div class="flex items-center gap-4 flex-shrink-0">
        <span class="font-label-bold mr-2 truncate max-w-[160px] whitespace-nowrap text-sm" title="${sessionScope.USERMODEL.fullName != null ? sessionScope.USERMODEL.fullName : 'Admin'}">${sessionScope.USERMODEL.fullName != null ? sessionScope.USERMODEL.fullName : 'Admin'}</span>
        <a href="${pageContext.request.contextPath}/logout" class="p-2 text-error hover:bg-error-container rounded-full transition-colors flex-shrink-0" title="Đăng xuất">
          <svg class="w-5 h-5"><use href="#icon-logout"/></svg>
        </a>
      </div>
    </div>
  </header>

  <div id="orderScrollContainer" class="flex-1 overflow-y-auto p-5 md:p-6 bg-[#f8fafc]">
    <div id="ordersPageContainer" class="max-w-[1440px] mx-auto space-y-5">
    <div class="flex flex-wrap justify-between items-center gap-3">
      <div>
        <h1 class="font-headline-md text-2xl font-bold text-on-surface">Quản lý Đơn hàng</h1>
        <p class="text-xs text-on-surface-variant mt-1">Quy trình xử lý hoa quả tươi: Tiếp nhận &rarr; Xác nhận &rarr; Đóng gói &rarr; Giao hàng hỏa tốc &rarr; Hoàn tất</p>
      </div>
      <div class="text-xs text-on-surface-variant bg-surface-container-lowest px-4 py-2 rounded-2xl border border-outline-variant shadow-sm flex items-center gap-2">
        <span class="w-2 h-2 rounded-full bg-primary animate-pulse"></span>
        <span>Tổng đơn khớp bộ lọc: <strong id="ordersFilteredTotalBadge" class="text-primary text-sm font-bold"><c:out value="${totalFilteredOrders != null ? totalFilteredOrders : orders.size()}"/></strong></span>
      </div>
    </div>

    <!-- THANH TÌM KIẾM VÀ BỘ LỌC ĐƠN HÀNG (THEO NGÀY THÁNG, TRẠNG THÁI, TỪ KHÓA) -->
    <div class="bg-surface-container-lowest p-4 md:p-5 rounded-2xl border border-outline-variant shadow-sm">
      <form id="orderFilterForm" onsubmit="event.preventDefault(); submitOrderFilterForm();" class="space-y-3.5">
        <div class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-12 gap-3 items-end">
          <!-- Tìm kiếm từ khóa -->
          <div class="lg:col-span-4">
            <label class="block text-[11px] font-bold text-on-surface-variant uppercase tracking-wider mb-1.5">
              <span class="flex items-center gap-1.5"><svg class="w-3.5 h-3.5"><use href="#icon-search"/></svg> Tìm kiếm đơn hàng</span>
            </label>
            <div class="relative">
              <input type="text" id="filterKeywordInput" name="keyword" value="<c:out value='${keyword}'/>"
                     oninput="debouncedOrderKeyword(this.value)"
                     placeholder="Mã ĐH, tên khách, SĐT..."
                     class="w-full pl-9 pr-3 py-2 text-xs rounded-xl border border-outline-variant bg-surface-container-low focus:bg-surface focus:border-primary outline-none transition-all">
              <svg class="w-4 h-4 text-on-surface-variant absolute left-2.5 top-1/2 -translate-y-1/2"><use href="#icon-receipt"/></svg>
            </div>
          </div>

          <!-- Lọc trạng thái đơn hàng -->
          <div class="lg:col-span-3">
            <label class="block text-[11px] font-bold text-on-surface-variant uppercase tracking-wider mb-1.5">
              <span class="flex items-center gap-1.5"><svg class="w-3.5 h-3.5"><use href="#icon-tune"/></svg> Lọc theo trạng thái đơn</span>
            </label>
            <select id="filterStatusSelect" name="status" onchange="applyOrderFilter({status: this.value, page: 1})"
                    class="w-full px-3 py-2 text-xs font-semibold rounded-xl border border-outline-variant bg-surface-container-low focus:bg-surface focus:border-primary outline-none transition-all cursor-pointer">
              <option value="ALL" ${selectedStatus == 'ALL' || empty selectedStatus ? 'selected' : ''}>Tất cả đơn hàng (${countAllOrders})</option>
              <option value="PENDING" ${selectedStatus == 'PENDING' ? 'selected' : ''}>1. Chờ duyệt / Đã đặt (${countPendingAll})</option>
              <option value="CONFIRMED" ${selectedStatus == 'CONFIRMED' ? 'selected' : ''}>2. Đã xác nhận — Chờ đóng gói (${countConfirmedAll})</option>
              <option value="PACKING" ${selectedStatus == 'PACKING' ? 'selected' : ''}>3. Đang đóng gói &amp; giữ lạnh (${countPackingAll})</option>
              <option value="READY_DISPATCH" ${selectedStatus == 'READY_DISPATCH' ? 'selected' : ''}>⚡ Sẵn sàng điều phối giao (${countReadyDispatchAll})</option>
              <option value="SHIPPING" ${selectedStatus == 'SHIPPING' ? 'selected' : ''}>4. Đang giao hàng (${countShippingAll})</option>
              <option value="DELIVERED" ${selectedStatus == 'DELIVERED' ? 'selected' : ''}>5. Đã giao — Chờ hoàn tất (${countDeliveredAll})</option>
              <option value="COMPLETED" ${selectedStatus == 'COMPLETED' ? 'selected' : ''}>Hoàn tất (${countCompletedAll})</option>
              <option value="FAILED" ${selectedStatus == 'FAILED' ? 'selected' : ''}>Giao thất bại — Cần xử lý (${countFailedAll})</option>
              <option value="RETURNED" ${selectedStatus == 'RETURNED' ? 'selected' : ''}>Đã hoàn hàng (${countReturnedAll})</option>
              <option value="CANCELLED" ${selectedStatus == 'CANCELLED' ? 'selected' : ''}>Đã hủy (${countCancelledAll})</option>
            </select>
          </div>

          <!-- Từ ngày -->
          <div class="lg:col-span-2">
            <label class="block text-[11px] font-bold text-on-surface-variant uppercase tracking-wider mb-1.5">
              <span class="flex items-center gap-1.5"><svg class="w-3.5 h-3.5"><use href="#icon-calendar"/></svg> Từ ngày</span>
            </label>
            <input type="date" id="filterStartDate" name="startDate" value="${startDate}"
                   onchange="submitOrderFilterForm()"
                   class="w-full px-3 py-2 text-xs rounded-xl border border-outline-variant bg-surface-container-low focus:bg-surface focus:border-primary outline-none transition-all">
          </div>

          <!-- Đến ngày -->
          <div class="lg:col-span-2">
            <label class="block text-[11px] font-bold text-on-surface-variant uppercase tracking-wider mb-1.5">
              <span class="flex items-center gap-1.5"><svg class="w-3.5 h-3.5"><use href="#icon-calendar"/></svg> Đến ngày</span>
            </label>
            <input type="date" id="filterEndDate" name="endDate" value="${endDate}"
                   onchange="submitOrderFilterForm()"
                   class="w-full px-3 py-2 text-xs rounded-xl border border-outline-variant bg-surface-container-low focus:bg-surface focus:border-primary outline-none transition-all">
          </div>

          <!-- Nút Đặt lại -->
          <div class="lg:col-span-1 flex items-center gap-2">
            <button type="button" onclick="resetOrderFilters()"
                    class="w-full py-2 px-3 bg-surface-container hover:bg-surface-container-high text-on-surface text-xs font-bold rounded-xl transition-all border border-outline-variant flex items-center justify-center gap-1 cursor-pointer" title="Đặt lại tất cả bộ lọc">
              <svg class="w-4 h-4"><use href="#icon-refresh"/></svg>
            </button>
          </div>
        </div>

        <!-- Quick Date Presets -->
        <div class="flex items-center gap-2 pt-2 border-t border-surface-variant text-xs flex-wrap">
          <span class="text-on-surface-variant text-[11px] font-medium">Chọn nhanh mốc:</span>
          <button type="button" onclick="setQuickDate('today')" class="px-2.5 py-1 rounded-xl bg-surface-container-low hover:bg-primary/10 hover:text-primary text-on-surface-variant font-medium text-[11px] border border-outline-variant transition-colors cursor-pointer">Hôm nay</button>
          <button type="button" onclick="setQuickDate('yesterday')" class="px-2.5 py-1 rounded-xl bg-surface-container-low hover:bg-primary/10 hover:text-primary text-on-surface-variant font-medium text-[11px] border border-outline-variant transition-colors cursor-pointer">Hôm qua</button>
          <button type="button" onclick="setQuickDate('7days')" class="px-2.5 py-1 rounded-xl bg-surface-container-low hover:bg-primary/10 hover:text-primary text-on-surface-variant font-medium text-[11px] border border-outline-variant transition-colors cursor-pointer">7 ngày qua</button>
          <button type="button" onclick="setQuickDate('thisMonth')" class="px-2.5 py-1 rounded-xl bg-surface-container-low hover:bg-primary/10 hover:text-primary text-on-surface-variant font-medium text-[11px] border border-outline-variant transition-colors cursor-pointer">Tháng này</button>
          <button type="button" onclick="setQuickDate('clear')" class="px-2.5 py-1 rounded-xl bg-slate-100 hover:bg-slate-200 text-slate-600 font-medium text-[11px] transition-colors ml-auto cursor-pointer">Xóa ngày</button>
        </div>
      </form>
    </div>

    <!-- VÙNG CẬP NHẬT AJAX (TABS TRẠNG THÁI + DUYỆT NHANH + BẢNG ĐƠN HÀNG + PHÂN TRANG) -->
    <div id="ordersWorkspaceContainer" class="space-y-4 transition-opacity duration-150">

      <!-- THANH CHỌN NHANH TRẠNG THÁI ĐƠN HÀNG (CLICK LÀ HIỆN ĐƠN TƯƠNG ỨNG NGAY) -->
      <div class="bg-surface-container-lowest p-3.5 rounded-2xl border border-outline-variant shadow-sm space-y-3">
        <div class="flex flex-wrap items-center gap-1.5">
          <button type="button" onclick="applyOrderFilter({status: 'ALL', page: 1})"
                  class="px-3 py-1.5 rounded-xl text-xs font-bold transition-all cursor-pointer ${selectedStatus == 'ALL' ? 'bg-primary text-white shadow-sm' : 'bg-surface-container-low hover:bg-surface-container text-on-surface-variant border border-outline-variant/60'}">
            Tất cả (${countAllOrders})
          </button>
          <button type="button" onclick="applyOrderFilter({status: 'PENDING', page: 1})"
                  class="px-3 py-1.5 rounded-xl text-xs font-bold transition-all cursor-pointer flex items-center gap-1.5 ${selectedStatus == 'PENDING' ? 'bg-amber-500 text-white shadow-sm' : 'bg-amber-50 hover:bg-amber-100 text-amber-800 border border-amber-200'}">
            <span class="w-1.5 h-1.5 rounded-full ${selectedStatus == 'PENDING' ? 'bg-white' : 'bg-amber-500'}"></span>
            Chờ duyệt (${countPendingAll})
          </button>
          <button type="button" onclick="applyOrderFilter({status: 'CONFIRMED', page: 1})"
                  class="px-3 py-1.5 rounded-xl text-xs font-bold transition-all cursor-pointer ${selectedStatus == 'CONFIRMED' ? 'bg-blue-600 text-white shadow-sm' : 'bg-blue-50 hover:bg-blue-100 text-blue-800 border border-blue-200'}">
            Đã xác nhận (${countConfirmedAll})
          </button>
          <button type="button" onclick="applyOrderFilter({status: 'PACKING', page: 1})"
                  class="px-3 py-1.5 rounded-xl text-xs font-bold transition-all cursor-pointer ${selectedStatus == 'PACKING' ? 'bg-indigo-600 text-white shadow-sm' : 'bg-indigo-50 hover:bg-indigo-100 text-indigo-800 border border-indigo-200'}">
            Đóng gói (${countPackingAll})
          </button>
          <button type="button" onclick="applyOrderFilter({status: 'SHIPPING', page: 1})"
                  class="px-3 py-1.5 rounded-xl text-xs font-bold transition-all cursor-pointer ${selectedStatus == 'SHIPPING' ? 'bg-sky-600 text-white shadow-sm' : 'bg-sky-50 hover:bg-sky-100 text-sky-800 border border-sky-200'}">
            Đang giao (${countShippingAll})
          </button>
          <button type="button" onclick="applyOrderFilter({status: 'DELIVERED', page: 1})"
                  class="px-3 py-1.5 rounded-xl text-xs font-bold transition-all cursor-pointer ${selectedStatus == 'DELIVERED' ? 'bg-emerald-600 text-white shadow-sm' : 'bg-emerald-50 hover:bg-emerald-100 text-emerald-800 border border-emerald-200'}">
            Đã giao (${countDeliveredAll})
          </button>
          <button type="button" onclick="applyOrderFilter({status: 'COMPLETED', page: 1})"
                  class="px-3 py-1.5 rounded-xl text-xs font-bold transition-all cursor-pointer ${selectedStatus == 'COMPLETED' ? 'bg-green-700 text-white shadow-sm' : 'bg-green-50 hover:bg-green-100 text-green-800 border border-green-200'}">
            Hoàn tất (${countCompletedAll})
          </button>
          <button type="button" onclick="applyOrderFilter({status: 'FAILED', page: 1})"
                  class="px-3 py-1.5 rounded-xl text-xs font-bold transition-all cursor-pointer ${selectedStatus == 'FAILED' ? 'bg-rose-600 text-white shadow-sm' : 'bg-rose-50 hover:bg-rose-100 text-rose-800 border border-rose-200'}">
            Thất bại (${countFailedAll})
          </button>
          <button type="button" onclick="applyOrderFilter({status: 'RETURNED', page: 1})"
                  class="px-3 py-1.5 rounded-xl text-xs font-bold transition-all cursor-pointer ${selectedStatus == 'RETURNED' ? 'bg-purple-600 text-white shadow-sm' : 'bg-purple-50 hover:bg-purple-100 text-purple-800 border border-purple-200'}">
            Hoàn hàng (${countReturnedAll})
          </button>
          <button type="button" onclick="applyOrderFilter({status: 'CANCELLED', page: 1})"
                  class="px-3 py-1.5 rounded-xl text-xs font-bold transition-all cursor-pointer ${selectedStatus == 'CANCELLED' ? 'bg-slate-700 text-white shadow-sm' : 'bg-slate-100 hover:bg-slate-200 text-slate-700 border border-slate-200'}">
            Đã hủy (${countCancelledAll})
          </button>
        </div>

        <!-- THANH DUYỆT NHANH GỌN GÀNG THEO TRẠNG THÁI -->
        <div class="pt-3 border-t border-surface-variant flex flex-wrap items-center justify-between gap-2.5">
          <div class="flex items-center gap-2 text-xs font-bold text-on-surface">
            <span class="w-7 h-7 rounded-xl bg-primary/10 text-primary flex items-center justify-center">
              <svg class="w-4 h-4"><use href="#icon-done-all"/></svg>
            </span>
            <span>Duyệt nhanh:</span>
            <span class="px-2 py-0.5 rounded-full text-[11px] font-bold ${countTotalNeedAction > 0 ? 'bg-amber-100 text-amber-800' : 'bg-emerald-100 text-emerald-700'}">
              ${countTotalNeedAction} đơn cần xử lý
            </span>
          </div>

          <div class="flex flex-wrap items-center gap-1.5">
            <button type="button" ${countPendingAll == 0 ? 'disabled' : ''}
                    onclick="runQuickBatchAction('APPROVE_AND_DISPATCH_ALL_PENDING', 'Duyệt & Điều phối tự động toàn bộ đơn chờ', ${countPendingAll})"
                    class="px-3 py-1.5 rounded-xl text-[11px] font-bold transition-all flex items-center gap-1 ${countPendingAll > 0 ? 'bg-gradient-to-r from-emerald-600 to-teal-600 hover:from-emerald-700 hover:to-teal-700 text-white shadow-xs cursor-pointer' : 'bg-slate-100 text-slate-400 cursor-not-allowed'}">
              <span>⚡ Duyệt &amp; Giao luôn (${countPendingAll})</span>
            </button>

            <button type="button" ${countPendingAll == 0 ? 'disabled' : ''}
                    onclick="runQuickBatchAction('APPROVE_ALL_PENDING', 'Duyệt tất cả đơn chờ xác nhận', ${countPendingAll})"
                    class="px-3 py-1.5 rounded-xl text-[11px] font-bold transition-all flex items-center gap-1 ${countPendingAll > 0 ? 'bg-blue-600 hover:bg-blue-700 text-white shadow-xs cursor-pointer' : 'bg-slate-100 text-slate-400 cursor-not-allowed'}">
              <span>✓ Duyệt đơn chờ (${countPendingAll})</span>
            </button>

            <button type="button" ${countConfirmedAll == 0 ? 'disabled' : ''}
                    onclick="runQuickBatchAction('PACK_ALL_CONFIRMED', 'Chuyển đóng gói toàn bộ đơn đã xác nhận', ${countConfirmedAll})"
                    class="px-3 py-1.5 rounded-xl text-[11px] font-bold transition-all flex items-center gap-1 ${countConfirmedAll > 0 ? 'bg-indigo-600 hover:bg-indigo-700 text-white shadow-xs cursor-pointer' : 'bg-slate-100 text-slate-400 cursor-not-allowed'}">
              <span>📦 Đóng gói (${countConfirmedAll})</span>
            </button>

            <button type="button" ${countReadyDispatchAll == 0 ? 'disabled' : ''}
                    onclick="runQuickBatchAction('AUTO_DISPATCH_ALL', 'Tự điều phối giao hàng (Hà Nội -> Shipper / Ngoại tỉnh -> ĐVVC thứ 3)', ${countReadyDispatchAll})"
                    class="px-3 py-1.5 rounded-xl text-[11px] font-bold transition-all flex items-center gap-1 ${countReadyDispatchAll > 0 ? 'bg-amber-500 hover:bg-amber-600 text-white shadow-xs cursor-pointer' : 'bg-slate-100 text-slate-400 cursor-not-allowed'}">
              <span>🚚 Tự điều phối (${countReadyDispatchAll})</span>
            </button>

            <button type="button" ${countShippingAll == 0 ? 'disabled' : ''}
                    onclick="runQuickBatchAction('DELIVER_ALL_SHIPPING', 'Xác nhận Đã giao cho các đơn Đang giao', ${countShippingAll})"
                    class="px-3 py-1.5 rounded-xl text-[11px] font-bold transition-all flex items-center gap-1 ${countShippingAll > 0 ? 'bg-emerald-600 hover:bg-emerald-700 text-white shadow-xs cursor-pointer' : 'bg-slate-100 text-slate-400 cursor-not-allowed'}">
              <span>✅ Đã giao (${countShippingAll})</span>
            </button>

            <button type="button" ${countDeliveredAll == 0 ? 'disabled' : ''}
                    onclick="runQuickBatchAction('COMPLETE_ALL_DELIVERED', 'Chốt Hoàn tất & +Điểm thưởng', ${countDeliveredAll})"
                    class="px-3 py-1.5 rounded-xl text-[11px] font-bold transition-all flex items-center gap-1 ${countDeliveredAll > 0 ? 'bg-green-700 hover:bg-green-800 text-white shadow-xs cursor-pointer' : 'bg-slate-100 text-slate-400 cursor-not-allowed'}">
              <span>🏆 Hoàn tất (${countDeliveredAll})</span>
            </button>

            <button type="button" ${countFailedAll == 0 ? 'disabled' : ''}
                    onclick="runQuickBatchAction('RETURN_ALL_FAILED', 'Hoàn kho toàn bộ đơn Giao thất bại', ${countFailedAll})"
                    class="px-3 py-1.5 rounded-xl text-[11px] font-bold transition-all flex items-center gap-1 ${countFailedAll > 0 ? 'bg-rose-600 hover:bg-rose-700 text-white shadow-xs cursor-pointer' : 'bg-slate-100 text-slate-400 cursor-not-allowed'}">
              <span>↩️ Hoàn kho lỗi (${countFailedAll})</span>
            </button>
          </div>
        </div>
      </div>

      <!-- BẢNG DANH SÁCH ĐƠN HÀNG GỌN GÀNG, BO GÓC ĐỒNG BỘ -->
      <div class="bg-surface-container-lowest rounded-2xl shadow-sm overflow-hidden border border-outline-variant">
        <div class="overflow-x-auto">
          <table class="w-full text-left border-collapse">
            <thead>
            <tr class="border-b border-surface-variant bg-surface-container-low text-on-surface-variant font-label-bold text-[11px] uppercase tracking-wider">
              <th class="py-3.5 px-4">Mã ĐH &amp; Thời gian</th>
              <th class="py-3.5 px-4">Khách nhận, Khu vực &amp; SĐT</th>
              <th class="py-3.5 px-3.5 text-right">Tổng tiền</th>
              <th class="py-3.5 px-3 text-center">PTTT</th>
              <th class="py-3.5 px-3 text-center">Thanh toán</th>
              <th class="py-3.5 px-4">Tiến độ &amp; ĐVVC</th>
              <th class="py-3.5 px-4 text-center">Duyệt nhanh trạng thái</th>
              <th class="py-3.5 px-4 text-center">Chi tiết &amp; In</th>
            </tr>
            </thead>
            <tbody class="divide-y divide-surface-variant text-xs">
          <c:forEach var="order" items="${orders}">
            <tr id="order-row-${order.id}" class="hover:bg-surface-bright transition-colors"
                data-order-id="${order.id}"
                data-has-email="${not empty order.userId || not empty order.customerEmail}"
                data-is-hanoi="${order.hanoiOrder}"
                data-region-name="<c:out value='${order.regionName}'/>">
              <td class="py-3.5 px-4 font-bold text-primary whitespace-nowrap cursor-pointer group" onclick="openOrderDetailModal('${order.id}')" title="Nhấn để xem chi tiết đơn hàng">
                <div class="group-hover:underline flex items-center gap-1.5">
                  <span><c:out value="${order.orderCode}"/></span>
                  <svg class="w-3.5 h-3.5 text-primary/60 opacity-0 group-hover:opacity-100 transition-opacity"><use href="#icon-eye"/></svg>
                </div>
                <div class="text-[10px] text-on-surface-variant font-normal mt-0.5">
                  <fmt:formatDate value="${order.createdAt}" pattern="dd/MM/yyyy HH:mm"/>
                </div>
              </td>
              <td class="py-3.5 px-4">
                <div class="flex items-center gap-1.5 flex-wrap">
                  <span class="font-bold text-on-surface"><c:out value="${order.recipientName != null ? order.recipientName : 'Khách vãng lai'}"/></span>
                  <c:choose>
                    <c:when test="${not empty order.userId}">
                      <span class="px-1.5 py-0.5 bg-emerald-50 text-emerald-700 rounded-md text-[9px] font-bold border border-emerald-200">Thành viên</span>
                    </c:when>
                    <c:otherwise>
                      <span class="px-1.5 py-0.5 bg-slate-100 text-slate-600 rounded-md text-[9px] font-bold border border-slate-200">Vãng lai</span>
                    </c:otherwise>
                  </c:choose>
                  <c:choose>
                    <c:when test="${order.hanoiOrder}">
                      <span class="px-1.5 py-0.5 bg-sky-50 text-sky-700 rounded-md text-[9px] font-bold border border-sky-200" title="Địa chỉ trong Hà Nội -> Điều phối Shipper hệ thống">📍 Hà Nội</span>
                    </c:when>
                    <c:otherwise>
                      <span class="px-1.5 py-0.5 bg-purple-50 text-purple-700 rounded-md text-[9px] font-bold border border-purple-200" title="Ngoài phạm vi Hà Nội -> Điều phối ĐVVC bên thứ 3">🚚 <c:out value="${order.regionName}"/> (3PL)</span>
                    </c:otherwise>
                  </c:choose>
                </div>
                <div class="text-on-surface-variant flex items-center gap-1 mt-0.5 text-[11px]">
                  <svg class="w-3.5 h-3.5 text-on-surface-variant/80"><use href="#icon-phone"/></svg> <c:out value="${order.phone}"/>
                </div>
                <c:if test="${not empty order.shippingAddress}">
                  <div class="text-on-surface-variant/75 text-[10px] truncate max-w-[195px]" title="<c:out value='${order.shippingAddress}'/>">
                    <c:out value="${order.shippingAddress}"/>
                  </div>
                </c:if>
              </td>
              <td class="py-3.5 px-3.5 text-right font-price-tag text-on-surface font-semibold whitespace-nowrap">
                <fmt:formatNumber value="${order.totalAmount}" type="number" groupingUsed="true"/> ₫
              </td>
              <td class="py-3.5 px-3 text-center text-on-surface-variant whitespace-nowrap"><c:out value="${order.paymentMethod}"/></td>
              <td id="order-pay-badge-${order.id}" class="py-3.5 px-3 text-center whitespace-nowrap">
                <c:choose>
                  <c:when test="${order.paymentStatus == 'PAID' || order.status == 'COMPLETED' || order.status == 'DELIVERED'}">
                    <button type="button" onclick="togglePaymentStatus(${order.id}, 'UNPAID')" title="Bấm để đổi sang Chưa TT" class="px-2.5 py-1 bg-green-100 hover:bg-green-200 text-green-700 rounded-full text-[11px] font-bold inline-flex items-center gap-1 cursor-pointer transition-colors">
                      <span class="w-1.5 h-1.5 rounded-full bg-green-600"></span> Đã TT
                    </button>
                  </c:when>
                  <c:otherwise>
                    <button type="button" onclick="togglePaymentStatus(${order.id}, 'PAID')" title="Bấm để xác nhận Đã TT" class="px-2.5 py-1 bg-amber-100 hover:bg-amber-200 text-amber-700 rounded-full text-[11px] font-bold inline-flex items-center gap-1 cursor-pointer transition-colors">
                      <span class="w-1.5 h-1.5 rounded-full bg-amber-500"></span> Chưa TT
                    </button>
                  </c:otherwise>
                </c:choose>
              </td>
              <td id="order-status-badge-${order.id}" class="py-3.5 px-4 whitespace-nowrap">
                <c:choose>
                  <c:when test="${order.status == 'PENDING'}">
                    <span class="px-2.5 py-1 bg-amber-50 text-amber-600 border border-amber-200 rounded-full text-[11px] font-bold inline-flex items-center gap-1">
                      <span class="w-1.5 h-1.5 rounded-full bg-amber-500"></span> 1. Đã đặt hàng
                    </span>
                  </c:when>
                  <c:when test="${order.status == 'CONFIRMED'}">
                    <span class="px-2.5 py-1 bg-blue-50 text-blue-600 border border-blue-200 rounded-full text-[11px] font-bold inline-flex items-center gap-1">
                      <span class="w-1.5 h-1.5 rounded-full bg-blue-500"></span> 2. Đã xác nhận
                    </span>
                  </c:when>
                  <c:when test="${order.status == 'PACKING'}">
                    <span class="px-2.5 py-1 bg-indigo-50 text-indigo-600 border border-indigo-200 rounded-full text-[11px] font-bold inline-flex items-center gap-1">
                      <span class="w-1.5 h-1.5 rounded-full bg-indigo-500"></span> 3. Đóng gói & Lạnh
                    </span>
                  </c:when>
                  <c:when test="${order.status == 'SHIPPING'}">
                    <span class="px-2.5 py-1 bg-sky-100 text-sky-700 border border-sky-300 rounded-full text-[11px] font-bold animate-pulse inline-flex items-center gap-1">
                      <span class="w-1.5 h-1.5 rounded-full bg-sky-500"></span> 4. Đang giao hàng
                    </span>
                  </c:when>
                  <c:when test="${order.status == 'DELIVERED'}">
                    <span class="px-2.5 py-1 bg-emerald-100 text-emerald-700 border border-emerald-300 rounded-full text-[11px] font-bold inline-flex items-center gap-1">
                      <span class="w-1.5 h-1.5 rounded-full bg-emerald-500"></span> 5. Đã giao
                    </span>
                  </c:when>
                  <c:when test="${order.status == 'COMPLETED'}">
                    <span class="px-2.5 py-1 bg-green-100 text-green-800 border border-green-300 rounded-full text-[11px] font-bold inline-flex items-center gap-1">
                      <span class="w-1.5 h-1.5 rounded-full bg-green-600"></span> Hoàn tất
                    </span>
                  </c:when>
                  <c:when test="${order.status == 'RETURNED'}">
                    <span class="px-2.5 py-1 bg-purple-100 text-purple-700 rounded-full text-[11px] font-bold inline-flex items-center gap-1">
                      <span class="w-1.5 h-1.5 rounded-full bg-purple-600"></span> Đã hoàn hàng
                    </span>
                  </c:when>
                  <c:when test="${order.status == 'FAILED'}">
                    <span class="px-2.5 py-1 bg-rose-100 text-rose-700 rounded-full text-[11px] font-bold inline-flex items-center gap-1">
                      <span class="w-1.5 h-1.5 rounded-full bg-rose-600"></span> Giao thất bại
                    </span>
                  </c:when>
                  <c:when test="${order.status == 'CANCELLED'}">
                    <span class="px-2.5 py-1 bg-red-100 text-red-700 rounded-full text-[11px] font-bold inline-flex items-center gap-1">
                      <span class="w-1.5 h-1.5 rounded-full bg-red-600"></span> Đã hủy
                    </span>
                  </c:when>
                  <c:otherwise>
                    <span class="px-2.5 py-1 bg-gray-100 text-gray-700 rounded-full text-[11px] font-bold"><c:out value="${order.status}"/></span>
                  </c:otherwise>
                </c:choose>
                <c:if test="${not empty order.shipper}">
                  <div class="text-[10px] text-on-surface-variant font-medium mt-1 truncate max-w-[165px]" title="${order.shipper.fullName} (${order.trackingNumber})">
                    ${order.thirdPartyCarrier ? '🚚' : '🛵'} <c:out value="${order.shipper.fullName}"/>
                  </div>
                </c:if>
              </td>
              <td id="order-actions-${order.id}" class="py-3.5 px-4 text-center">
                <div class="flex items-center justify-center gap-1.5 flex-wrap">
                  <!-- Bước 1: PENDING -> CONFIRMED -->
                  <c:if test="${order.status == 'PENDING'}">
                    <form action="${pageContext.request.contextPath}/admin/orders" method="POST" class="inline" onsubmit="handleOrderStatusSubmit(event, this)">
                      <input type="hidden" name="action" value="updateStatus">
                      <input type="hidden" name="orderId" value="${order.id}">
                      <input type="hidden" name="status" value="CONFIRMED">
                      <input type="hidden" name="filterStatus" value="${selectedStatus}">
                      <input type="hidden" name="startDate" value="${startDate}">
                      <input type="hidden" name="endDate" value="${endDate}">
                      <input type="hidden" name="keyword" value="${keyword}">
                      <button type="submit" class="px-2.5 py-1.5 bg-blue-600 text-white hover:bg-blue-700 rounded-lg font-bold text-[11px] flex items-center gap-1 shadow-sm transition-all" title="Xác nhận đơn">
                        <svg class="w-3.5 h-3.5"><use href="#icon-check"/></svg> Xác nhận
                      </button>
                    </form>
                  </c:if>

                  <!-- Bước 2: CONFIRMED -> PACKING -->
                  <c:if test="${order.status == 'CONFIRMED'}">
                    <form action="${pageContext.request.contextPath}/admin/orders" method="POST" class="inline" onsubmit="handleOrderStatusSubmit(event, this)">
                      <input type="hidden" name="action" value="updateStatus">
                      <input type="hidden" name="orderId" value="${order.id}">
                      <input type="hidden" name="status" value="PACKING">
                      <input type="hidden" name="filterStatus" value="${selectedStatus}">
                      <input type="hidden" name="startDate" value="${startDate}">
                      <input type="hidden" name="endDate" value="${endDate}">
                      <input type="hidden" name="keyword" value="${keyword}">
                      <button type="submit" class="px-2.5 py-1.5 bg-indigo-600 text-white hover:bg-indigo-700 rounded-lg font-bold text-[11px] flex items-center gap-1 shadow-sm transition-all" title="Đóng gói & Giữ nhiệt lạnh">
                        <svg class="w-3.5 h-3.5"><use href="#icon-inventory"/></svg> Đóng gói
                      </button>
                    </form>
                  </c:if>

                  <!-- Bước 3: PACKING / CONFIRMED -> ĐIỀU PHỐI TỰ ĐỘNG HOẶC CHỌN SHIPPER/ĐVVC -->
                  <c:if test="${order.status == 'PACKING' || order.status == 'CONFIRMED'}">
                    <button type="button"
                            onclick="autoDispatchSingleRow('${order.id}', '${order.orderCode}', ${order.hanoiOrder}, '<c:out value="${order.regionName}"/>', this)"
                            class="px-2.5 py-1.5 ${order.hanoiOrder ? 'bg-teal-600 hover:bg-teal-700' : 'bg-purple-600 hover:bg-purple-700'} text-white rounded-lg font-bold text-[11px] flex items-center gap-1 shadow-sm transition-all"
                            title="${order.hanoiOrder ? 'Tự động điều phối ngẫu nhiên cho Shipper hệ thống (Hà Nội)' : 'Tự động điều phối cho ĐVVC bên thứ 3 (Ngoài Hà Nội)'}">
                      <span>⚡ ${order.hanoiOrder ? 'Tự điều phối (HN)' : 'Đẩy ĐVVC thứ 3'}</span>
                    </button>
                    <button type="button" onclick="openDispatchModal('${order.id}', '${order.orderCode}', '<c:out value="${order.recipientName}"/>', '<c:out value="${order.shippingAddress}"/>', '${order.deliverySlot}', ${order.hanoiOrder}, '<c:out value="${order.regionName}"/>')"
                            class="px-2 py-1.5 bg-amber-500 text-white hover:bg-amber-600 rounded-lg font-bold text-[11px] flex items-center gap-1 shadow-sm transition-all" title="Tùy chọn Shipper nội bộ hoặc ĐVVC bên thứ 3">
                      <svg class="w-3.5 h-3.5"><use href="#icon-shipper"/></svg> Chọn
                    </button>
                  </c:if>

                  <!-- Bước 4: SHIPPING -> DELIVERED / FAILED / RETURNED -->
                  <c:if test="${order.status == 'SHIPPING'}">
                    <form action="${pageContext.request.contextPath}/admin/orders" method="POST" class="inline" onsubmit="handleOrderStatusSubmit(event, this)">
                      <input type="hidden" name="action" value="updateStatus">
                      <input type="hidden" name="orderId" value="${order.id}">
                      <input type="hidden" name="status" value="DELIVERED">
                      <input type="hidden" name="filterStatus" value="${selectedStatus}">
                      <input type="hidden" name="startDate" value="${startDate}">
                      <input type="hidden" name="endDate" value="${endDate}">
                      <input type="hidden" name="keyword" value="${keyword}">
                      <button type="submit" class="px-2.5 py-1.5 bg-emerald-600 text-white hover:bg-emerald-700 rounded-lg font-bold text-[11px] flex items-center gap-1 shadow-sm transition-all" title="Xác nhận đã giao hoa quả">
                        <svg class="w-3.5 h-3.5"><use href="#icon-done-all"/></svg> Đã giao
                      </button>
                    </form>
                    <form action="${pageContext.request.contextPath}/admin/orders" method="POST" class="inline" onsubmit="handleOrderStatusSubmit(event, this)">
                      <input type="hidden" name="action" value="updateStatus">
                      <input type="hidden" name="orderId" value="${order.id}">
                      <input type="hidden" name="status" value="FAILED">
                      <input type="hidden" name="filterStatus" value="${selectedStatus}">
                      <input type="hidden" name="startDate" value="${startDate}">
                      <input type="hidden" name="endDate" value="${endDate}">
                      <input type="hidden" name="keyword" value="${keyword}">
                      <button type="submit" class="p-1.5 bg-rose-50 text-rose-600 hover:bg-rose-600 hover:text-white rounded-lg transition-colors" title="Giao thất bại">
                        <svg class="w-3.5 h-3.5"><use href="#icon-close"/></svg>
                      </button>
                    </form>
                  </c:if>

                  <!-- Bước 5: DELIVERED -> COMPLETED -->
                  <c:if test="${order.status == 'DELIVERED'}">
                    <form action="${pageContext.request.contextPath}/admin/orders" method="POST" class="inline" onsubmit="handleOrderStatusSubmit(event, this)">
                      <input type="hidden" name="action" value="updateStatus">
                      <input type="hidden" name="orderId" value="${order.id}">
                      <input type="hidden" name="status" value="COMPLETED">
                      <input type="hidden" name="filterStatus" value="${selectedStatus}">
                      <input type="hidden" name="startDate" value="${startDate}">
                      <input type="hidden" name="endDate" value="${endDate}">
                      <input type="hidden" name="keyword" value="${keyword}">
                      <button type="submit" class="px-2.5 py-1.5 bg-green-700 text-white hover:bg-green-800 rounded-lg font-bold text-[11px] flex items-center gap-1 shadow-sm transition-all" title="Đơn hoàn tất thành công">
                        <svg class="w-3.5 h-3.5"><use href="#icon-claim"/></svg> Hoàn tất
                      </button>
                    </form>
                  </c:if>

                  <!-- Nút Hủy Đơn (Chỉ cho phép khi chưa giao) -->
                  <c:if test="${order.status == 'PENDING' || order.status == 'CONFIRMED' || order.status == 'PACKING'}">
                    <form action="${pageContext.request.contextPath}/admin/orders" method="POST" class="inline" onsubmit="return confirmCancelOrder(event, this);">
                      <input type="hidden" name="action" value="updateStatus">
                      <input type="hidden" name="orderId" value="${order.id}">
                      <input type="hidden" name="status" value="CANCELLED">
                      <input type="hidden" name="filterStatus" value="${selectedStatus}">
                      <input type="hidden" name="startDate" value="${startDate}">
                      <input type="hidden" name="endDate" value="${endDate}">
                      <input type="hidden" name="keyword" value="${keyword}">
                      <button type="submit" class="p-1.5 bg-red-50 text-red-600 hover:bg-red-600 hover:text-white rounded-lg transition-colors" title="Hủy đơn & hoàn kho">
                        <svg class="w-3.5 h-3.5"><use href="#icon-close"/></svg>
                      </button>
                    </form>
                  </c:if>

                  <!-- Nút Hoàn hàng cho đơn lỗi -->
                  <c:if test="${order.status == 'FAILED'}">
                    <form action="${pageContext.request.contextPath}/admin/orders" method="POST" class="inline" onsubmit="handleOrderStatusSubmit(event, this)">
                      <input type="hidden" name="action" value="updateStatus">
                      <input type="hidden" name="orderId" value="${order.id}">
                      <input type="hidden" name="status" value="RETURNED">
                      <input type="hidden" name="filterStatus" value="${selectedStatus}">
                      <input type="hidden" name="startDate" value="${startDate}">
                      <input type="hidden" name="endDate" value="${endDate}">
                      <input type="hidden" name="keyword" value="${keyword}">
                      <button type="submit" class="p-1.5 bg-purple-50 text-purple-600 hover:bg-purple-600 hover:text-white rounded-lg transition-colors" title="Báo hoàn kho">
                        <svg class="w-3.5 h-3.5"><use href="#icon-refresh"/></svg>
                      </button>
                    </form>
                  </c:if>
                </div>
              </td>
              <td class="py-3.5 px-4 text-center whitespace-nowrap">
                <div class="flex items-center justify-center gap-1">
                  <button type="button" onclick="openOrderDetailModal('${order.id}')" class="text-primary hover:text-primary-container p-1.5 rounded-xl hover:bg-primary/10 transition-colors cursor-pointer" title="Xem chi tiết đơn hàng">
                    <svg class="w-4 h-4"><use href="#icon-eye"/></svg>
                  </button>
                  <a href="${pageContext.request.contextPath}/admin/orders/export-invoice?orderCode=${order.orderCode}" class="text-primary hover:text-primary-container p-1.5 rounded-xl hover:bg-primary/10 transition-colors" title="Xuất hóa đơn PDF">
                    <svg class="w-4 h-4"><use href="#icon-print"/></svg>
                  </a>
                </div>
              </td>
            </tr>
          </c:forEach>
          <c:if test="${empty orders}">
            <tr>
              <td colspan="8" class="text-center py-12 text-on-surface-variant">
                <svg class="w-12 h-12 text-outline mb-2 mx-auto"><use href="#icon-inventory"/></svg>
                <p class="font-medium">Không tìm thấy đơn hàng nào ở trạng thái này.</p>
                <p class="text-xs text-on-surface-variant/70 mt-1">Bạn có thể chọn tab trạng thái khác hoặc đặt lại bộ lọc.</p>
              </td>
            </tr>
          </c:if>
          </tbody>
        </table>
        </div>

        <!-- PHÂN TRANG AJAX GỌN ĐẸP -->
        <c:if test="${totalPages > 1}">
          <div class="px-5 py-3.5 bg-surface-container-low border-t border-surface-variant flex flex-wrap items-center justify-between gap-3">
            <span class="text-xs text-on-surface-variant">
              Trang <strong>${currentPage}</strong> / ${totalPages} • Tổng ${totalFilteredOrders} đơn hàng
            </span>
            <div class="flex items-center gap-1 flex-wrap">
              <c:forEach begin="1" end="${totalPages}" var="p">
                <button type="button" onclick="applyOrderFilter({page: ${p}})"
                        class="w-8 h-8 rounded-xl text-xs font-bold flex items-center justify-center transition-all cursor-pointer ${currentPage == p ? 'bg-primary text-white shadow-sm' : 'bg-surface-container hover:bg-surface-container-high text-on-surface'}">
                  ${p}
                </button>
              </c:forEach>
            </div>
          </div>
        </c:if>
      </div>
    </div><!-- /ordersWorkspaceContainer -->
    </div><!-- /ordersPageContainer -->
  </div>
</main>

<!-- TOAST THÔNG BÁO NỔI -->
<div id="toastContainer" class="fixed bottom-6 right-6 z-50 flex flex-col gap-2 pointer-events-none"></div>

<script>
  const ORDERS_ENDPOINT = '${pageContext.request.contextPath}/admin/orders';
  const orderFilterState = {
    keyword: '<c:out value="${keyword}"/>',
    status: '${selectedStatus}',
    startDate: '${startDate}',
    endDate: '${endDate}',
    page: ${currentPage != null ? currentPage : 1}
  };
  let orderKeywordTimer = null;
  let orderFetchController = null;

  function buildOrdersQueryUrl(state) {
    const params = new URLSearchParams();
    if (state.keyword && state.keyword.trim() !== '') params.set('keyword', state.keyword.trim());
    if (state.status && state.status !== 'ALL') params.set('status', state.status);
    if (state.startDate) params.set('startDate', state.startDate);
    if (state.endDate) params.set('endDate', state.endDate);
    if (state.page && state.page > 1) params.set('page', String(state.page));
    const q = params.toString();
    return q ? (ORDERS_ENDPOINT + '?' + q) : ORDERS_ENDPOINT;
  }

  function applyOrderFilter(overrides) {
    Object.assign(orderFilterState, overrides || {});
    const statusSel = document.getElementById('filterStatusSelect');
    if (statusSel && orderFilterState.status) {
      statusSel.value = orderFilterState.status;
    }
    const url = buildOrdersQueryUrl(orderFilterState);
    const scrollEl = document.getElementById('orderScrollContainer');
    const savedScrollTop = scrollEl ? scrollEl.scrollTop : 0;
    const workspace = document.getElementById('ordersWorkspaceContainer');

    if (orderFetchController) orderFetchController.abort();
    orderFetchController = new AbortController();
    if (workspace) workspace.style.opacity = '0.55';

    fetch(url, { credentials: 'same-origin', cache: 'no-store', signal: orderFetchController.signal })
      .then(res => res.text())
      .then(html => {
        const doc = new DOMParser().parseFromString(html, 'text/html');
        const newWorkspace = doc.getElementById('ordersWorkspaceContainer');
        const newTotalBadge = doc.getElementById('ordersFilteredTotalBadge');
        const newStatusSelect = doc.getElementById('filterStatusSelect');

        if (newWorkspace && workspace) {
          workspace.innerHTML = newWorkspace.innerHTML;
        }
        if (newTotalBadge) {
          const curTotal = document.getElementById('ordersFilteredTotalBadge');
          if (curTotal) curTotal.innerText = newTotalBadge.innerText;
        }
        if (newStatusSelect && statusSel) {
          statusSel.innerHTML = newStatusSelect.innerHTML;
          statusSel.value = orderFilterState.status || 'ALL';
        }
        window.history.replaceState({}, '', url);
        if (workspace) workspace.style.opacity = '1';
        if (scrollEl) scrollEl.scrollTop = savedScrollTop;
      })
      .catch(err => {
        if (err.name !== 'AbortError' && workspace) workspace.style.opacity = '1';
      });
  }

  function submitOrderFilterForm() {
    applyOrderFilter({
      keyword: document.getElementById('filterKeywordInput')?.value || '',
      status: document.getElementById('filterStatusSelect')?.value || 'ALL',
      startDate: document.getElementById('filterStartDate')?.value || '',
      endDate: document.getElementById('filterEndDate')?.value || '',
      page: 1
    });
  }

  function debouncedOrderKeyword(val) {
    clearTimeout(orderKeywordTimer);
    orderKeywordTimer = setTimeout(() => {
      applyOrderFilter({ keyword: val, page: 1 });
    }, 350);
  }

  function resetOrderFilters() {
    const kw = document.getElementById('filterKeywordInput');
    const st = document.getElementById('filterStatusSelect');
    const sd = document.getElementById('filterStartDate');
    const ed = document.getElementById('filterEndDate');
    if (kw) kw.value = '';
    if (st) st.value = 'ALL';
    if (sd) sd.value = '';
    if (ed) ed.value = '';
    applyOrderFilter({ keyword: '', status: 'ALL', startDate: '', endDate: '', page: 1 });
  }

  // 1. CHỌN NHANH MỐC THỜI GIAN LỌC (AJAX - KHÔNG NHẢY TRANG)
  function setQuickDate(type) {
    const startInput = document.getElementById('filterStartDate');
    const endInput = document.getElementById('filterEndDate');
    const today = new Date();

    function formatDate(d) {
      const year = d.getFullYear();
      const month = String(d.getMonth() + 1).padStart(2, '0');
      const day = String(d.getDate()).padStart(2, '0');
      return year + '-' + month + '-' + day;
    }

    if (type === 'today') {
      const str = formatDate(today);
      startInput.value = str;
      endInput.value = str;
    } else if (type === 'yesterday') {
      const y = new Date(today);
      y.setDate(y.getDate() - 1);
      const str = formatDate(y);
      startInput.value = str;
      endInput.value = str;
    } else if (type === '7days') {
      const past = new Date(today);
      past.setDate(past.getDate() - 7);
      startInput.value = formatDate(past);
      endInput.value = formatDate(today);
    } else if (type === 'thisMonth') {
      const firstDay = new Date(today.getFullYear(), today.getMonth(), 1);
      startInput.value = formatDate(firstDay);
      endInput.value = formatDate(today);
    } else if (type === 'clear') {
      startInput.value = '';
      endInput.value = '';
    }
    submitOrderFilterForm();
  }

  // 2. KHÔI PHỤC VỊ TRÍ CUỘN SAU KHI LOAD TRANG
  window.addEventListener('DOMContentLoaded', () => {
    const container = document.getElementById('orderScrollContainer');
    const savedScroll = sessionStorage.getItem('adminOrdersScrollTop');
    if (container && savedScroll !== null) {
      container.scrollTop = parseInt(savedScroll, 10);
      sessionStorage.removeItem('adminOrdersScrollTop');
    } else if (window.location.hash) {
      const target = document.querySelector(window.location.hash);
      if (target) {
        target.scrollIntoView({ behavior: 'smooth', block: 'center' });
        target.classList.add('bg-primary/10');
        setTimeout(() => target.classList.remove('bg-primary/10'), 2500);
      }
    }
  });

  function saveCurrentScroll() {
    const container = document.getElementById('orderScrollContainer');
    if (container) {
      sessionStorage.setItem('adminOrdersScrollTop', container.scrollTop);
    }
  }

  // 3. XÁC NHẬN HỦY ĐƠN
  function confirmCancelOrder(event, form) {
    const reasonInput = prompt('Bạn có chắc muốn hủy đơn này? Tồn kho hoa quả sẽ được hoàn lại tự động.\nNhập lý do hủy đơn (nếu có):', '');
    if (reasonInput === null) {
      event.preventDefault();
      return false;
    }
    let reasonField = form.querySelector('input[name="cancelReason"]');
    if (!reasonField) {
      reasonField = document.createElement('input');
      reasonField.type = 'hidden';
      reasonField.name = 'cancelReason';
      form.appendChild(reasonField);
    }
    reasonField.value = reasonInput.trim() || 'Quản trị viên hủy đơn';
    handleOrderStatusSubmit(event, form);
    return false;
  }

  // 4. XỬ LÝ AJAX CẬP NHẬT TRẠNG THÁI KHÔNG LÀM NHẢY VỊ TRÍ CUỘN
  async function handleOrderStatusSubmit(event, form) {
    event.preventDefault();
    saveCurrentScroll();

    const btn = form.querySelector('button[type="submit"]');
    if (!btn) return;

    const originalHtml = btn.innerHTML;
    btn.disabled = true;
    btn.innerHTML = '<svg class="w-3.5 h-3.5 animate-spin inline-block"><use href="#icon-spinner"/></svg>';

    const formData = new FormData(form);
    const orderId = formData.get('orderId');
    const newStatus = formData.get('status');
    const contextPath = '${pageContext.request.contextPath}';

    try {
      const response = await fetch(form.action, {
        method: 'POST',
        headers: {
          'X-Requested-With': 'XMLHttpRequest',
          'Accept': 'application/json',
          'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8'
        },
        body: new URLSearchParams(formData).toString()
      });

      if (response.ok) {
        const data = await response.json();
        if (data.success) {
          const row = document.getElementById('order-row-' + orderId);
          const hasEmail = row ? (row.getAttribute('data-has-email') === 'true') : false;

          updateRowStatusInPlace(orderId, newStatus, contextPath, hasEmail);
          showToast('Cập nhật trạng thái đơn #' + orderId + ' thành công!', 'success');
        } else {
          showToast('Lỗi: ' + (data.message || 'Không thể cập nhật'), 'error');
          btn.disabled = false;
          btn.innerHTML = originalHtml;
        }
      } else {
        form.submit();
      }
    } catch (err) {
      console.error('AJAX error, falling back to form submit:', err);
      form.submit();
    }
  }

  // 5. CẬP NHẬT GIAO DIỆN DÒNG ĐƠN HÀNG NGAY TẠI CHỖ (IN-PLACE DOM UPDATE)
  function updateRowStatusInPlace(orderId, status, contextPath, hasEmail) {
    const badgeCell = document.getElementById('order-status-badge-' + orderId);
    const actionsCell = document.getElementById('order-actions-' + orderId);
    if (!badgeCell || !actionsCell) return;

    // A. Cập nhật Badge
    let badgeHtml = '';
    switch (status) {
      case 'PENDING':
        badgeHtml = '<span class="px-2.5 py-1 bg-amber-50 text-amber-600 border border-amber-200 rounded-full text-[11px] font-bold inline-flex items-center gap-1"><span class="w-1.5 h-1.5 rounded-full bg-amber-500"></span> 1. Đã đặt hàng</span>';
        break;
      case 'CONFIRMED':
        badgeHtml = '<span class="px-2.5 py-1 bg-blue-50 text-blue-600 border border-blue-200 rounded-full text-[11px] font-bold inline-flex items-center gap-1"><span class="w-1.5 h-1.5 rounded-full bg-blue-500"></span> 2. Đã xác nhận</span>';
        break;
      case 'PACKING':
        badgeHtml = '<span class="px-2.5 py-1 bg-indigo-50 text-indigo-600 border border-indigo-200 rounded-full text-[11px] font-bold inline-flex items-center gap-1"><span class="w-1.5 h-1.5 rounded-full bg-indigo-500"></span> 3. Đóng gói & Lạnh</span>';
        break;
      case 'SHIPPING':
        badgeHtml = '<span class="px-2.5 py-1 bg-sky-100 text-sky-700 border border-sky-300 rounded-full text-[11px] font-bold animate-pulse inline-flex items-center gap-1"><span class="w-1.5 h-1.5 rounded-full bg-sky-500"></span> 4. Đang giao hàng</span>';
        break;
      case 'DELIVERED':
        badgeHtml = '<span class="px-2.5 py-1 bg-emerald-100 text-emerald-700 border border-emerald-300 rounded-full text-[11px] font-bold inline-flex items-center gap-1"><span class="w-1.5 h-1.5 rounded-full bg-emerald-500"></span> 5. Đã giao</span>';
        break;
      case 'COMPLETED':
        badgeHtml = '<span class="px-2.5 py-1 bg-green-100 text-green-800 border border-green-300 rounded-full text-[11px] font-bold inline-flex items-center gap-1"><span class="w-1.5 h-1.5 rounded-full bg-green-600"></span> Hoàn tất</span>';
        break;
      case 'FAILED':
        badgeHtml = '<span class="px-2.5 py-1 bg-rose-100 text-rose-700 rounded-full text-[11px] font-bold inline-flex items-center gap-1"><span class="w-1.5 h-1.5 rounded-full bg-rose-600"></span> Giao thất bại</span>';
        break;
      case 'RETURNED':
        badgeHtml = '<span class="px-2.5 py-1 bg-purple-100 text-purple-700 rounded-full text-[11px] font-bold inline-flex items-center gap-1"><span class="w-1.5 h-1.5 rounded-full bg-purple-600"></span> Đã hoàn hàng</span>';
        break;
      case 'CANCELLED':
        badgeHtml = '<span class="px-2.5 py-1 bg-red-100 text-red-700 rounded-full text-[11px] font-bold inline-flex items-center gap-1"><span class="w-1.5 h-1.5 rounded-full bg-red-600"></span> Đã hủy</span>';
        break;
      default:
        badgeHtml = '<span class="px-2.5 py-1 bg-gray-100 text-gray-700 rounded-full text-[11px] font-bold">' + status + '</span>';
    }
    badgeCell.innerHTML = badgeHtml;

    // Cập nhật trạng thái thanh toán tự động nếu đơn đã giao hoặc hoàn tất
    if (status === 'DELIVERED' || status === 'COMPLETED') {
      const payBadge = document.getElementById('order-pay-badge-' + orderId);
      if (payBadge) {
        payBadge.innerHTML = '<button type="button" onclick="togglePaymentStatus(' + orderId + ', \'UNPAID\')" title="Bấm để đổi sang Chưa TT" class="px-2.5 py-1 bg-green-100 hover:bg-green-200 text-green-700 rounded-full text-[11px] font-bold inline-flex items-center gap-1 cursor-pointer transition-colors"><span class="w-1.5 h-1.5 rounded-full bg-green-600"></span> Đã TT</button>';
      }
    }

    // B. Cập nhật Action Buttons tương ứng
    const ctxPath = '${pageContext.request.contextPath}';
    const rowEl = document.getElementById('order-row-' + orderId);
    const isHanoiRow = rowEl ? (rowEl.getAttribute('data-is-hanoi') === 'true') : true;
    const regionNameRow = rowEl ? (rowEl.getAttribute('data-region-name') || 'Hà Nội') : 'Hà Nội';
    const autoBtnBg = isHanoiRow ? 'bg-teal-600 hover:bg-teal-700' : 'bg-purple-600 hover:bg-purple-700';
    const autoBtnLabel = isHanoiRow ? '⚡ Tự điều phối (HN)' : '⚡ Đẩy ĐVVC thứ 3';

    let actionsHtml = '<div class="flex items-center justify-center gap-1.5 flex-wrap">';
    
    if (status === 'CONFIRMED') {
      actionsHtml += `
        <form action="\${ctxPath}/admin/orders" method="POST" class="inline" onsubmit="handleOrderStatusSubmit(event, this)">
          <input type="hidden" name="action" value="updateStatus">
          <input type="hidden" name="orderId" value="\${orderId}">
          <input type="hidden" name="status" value="PACKING">
          <button type="submit" class="px-2.5 py-1.5 bg-indigo-600 text-white hover:bg-indigo-700 rounded-lg font-bold text-[11px] flex items-center gap-1 shadow-sm transition-all" title="Đóng gói & Giữ nhiệt lạnh">
            <svg class="w-3.5 h-3.5"><use href="#icon-inventory"/></svg> Đóng gói
          </button>
        </form>
        <button type="button" onclick="autoDispatchSingleRow('\${orderId}', '\${orderId}', \${isHanoiRow}, '\${regionNameRow}', this)"
                class="px-2.5 py-1.5 \${autoBtnBg} text-white rounded-lg font-bold text-[11px] flex items-center gap-1 shadow-sm transition-all">
          <span>\${autoBtnLabel}</span>
        </button>
        <form action="\${ctxPath}/admin/orders" method="POST" class="inline" onsubmit="return confirmCancelOrder(event, this);">
          <input type="hidden" name="action" value="updateStatus">
          <input type="hidden" name="orderId" value="\${orderId}">
          <input type="hidden" name="status" value="CANCELLED">
          <button type="submit" class="p-1.5 bg-red-50 text-red-600 hover:bg-red-600 hover:text-white rounded-lg transition-colors" title="Hủy đơn & hoàn kho">
            <svg class="w-3.5 h-3.5"><use href="#icon-close"/></svg>
          </button>
        </form>
      `;
    } else if (status === 'PACKING') {
      actionsHtml += `
        <button type="button" onclick="autoDispatchSingleRow('\${orderId}', '\${orderId}', \${isHanoiRow}, '\${regionNameRow}', this)"
                class="px-2.5 py-1.5 \${autoBtnBg} text-white rounded-lg font-bold text-[11px] flex items-center gap-1 shadow-sm transition-all">
          <span>\${autoBtnLabel}</span>
        </button>
        <form action="\${ctxPath}/admin/orders" method="POST" class="inline" onsubmit="return confirmCancelOrder(event, this);">
          <input type="hidden" name="action" value="updateStatus">
          <input type="hidden" name="orderId" value="\${orderId}">
          <input type="hidden" name="status" value="CANCELLED">
          <button type="submit" class="p-1.5 bg-red-50 text-red-600 hover:bg-red-600 hover:text-white rounded-lg transition-colors" title="Hủy đơn & hoàn kho">
            <svg class="w-3.5 h-3.5"><use href="#icon-close"/></svg>
          </button>
        </form>
      `;
    } else if (status === 'SHIPPING') {
      actionsHtml += `
        <form action="\${ctxPath}/admin/orders" method="POST" class="inline" onsubmit="handleOrderStatusSubmit(event, this)">
          <input type="hidden" name="action" value="updateStatus">
          <input type="hidden" name="orderId" value="\${orderId}">
          <input type="hidden" name="status" value="DELIVERED">
          <button type="submit" class="px-2.5 py-1.5 bg-emerald-600 text-white hover:bg-emerald-700 rounded-lg font-bold text-[11px] flex items-center gap-1 shadow-sm transition-all" title="Xác nhận đã giao hoa quả">
            <svg class="w-3.5 h-3.5"><use href="#icon-done-all"/></svg> Đã giao
          </button>
        </form>
        <form action="\${ctxPath}/admin/orders" method="POST" class="inline" onsubmit="handleOrderStatusSubmit(event, this)">
          <input type="hidden" name="action" value="updateStatus">
          <input type="hidden" name="orderId" value="\${orderId}">
          <input type="hidden" name="status" value="FAILED">
          <button type="submit" class="p-1.5 bg-rose-50 text-rose-600 hover:bg-rose-600 hover:text-white rounded-lg transition-colors" title="Giao thất bại">
            <svg class="w-3.5 h-3.5"><use href="#icon-close"/></svg>
          </button>
        </form>
      `;
    } else if (status === 'DELIVERED') {
      actionsHtml += `
        <form action="\${ctxPath}/admin/orders" method="POST" class="inline" onsubmit="handleOrderStatusSubmit(event, this)">
          <input type="hidden" name="action" value="updateStatus">
          <input type="hidden" name="orderId" value="\${orderId}">
          <input type="hidden" name="status" value="COMPLETED">
          <button type="submit" class="px-2.5 py-1.5 bg-green-700 text-white hover:bg-green-800 rounded-lg font-bold text-[11px] flex items-center gap-1 shadow-sm transition-all" title="Đơn hoàn tất thành công">
            <svg class="w-3.5 h-3.5"><use href="#icon-claim"/></svg> Hoàn tất
          </button>
        </form>
      `;
    } else if (status === 'FAILED') {
      actionsHtml += `
        <form action="\${ctxPath}/admin/orders" method="POST" class="inline" onsubmit="handleOrderStatusSubmit(event, this)">
          <input type="hidden" name="action" value="updateStatus">
          <input type="hidden" name="orderId" value="\${orderId}">
          <input type="hidden" name="status" value="RETURNED">
          <button type="submit" class="p-1.5 bg-purple-50 text-purple-600 hover:bg-purple-600 hover:text-white rounded-lg transition-colors" title="Báo hoàn kho">
            <svg class="w-3.5 h-3.5"><use href="#icon-refresh"/></svg>
          </button>
        </form>
      `;
    } else {
      actionsHtml += '<span class="text-[11px] text-on-surface-variant italic">Đã kết thúc</span>';
    }

    actionsHtml += '</div>';
    actionsCell.innerHTML = actionsHtml;

    // Hiệu ứng highlight dòng vừa được cập nhật
    const row = document.getElementById('order-row-' + orderId);
    if (row) {
      row.classList.add('bg-primary/10');
      setTimeout(() => row.classList.remove('bg-primary/10'), 1500);
    }
  }

  // 6. THÔNG BÁO TOAST NỔI HIỆN ĐẠI
  function showToast(message, type = 'success') {
    const container = document.getElementById('toastContainer');
    if (!container) return;

    const toast = document.createElement('div');
    const isSuccess = (type === 'success');
    const bgClass = isSuccess ? 'bg-emerald-600' : 'bg-red-600';
    const iconId = isSuccess ? 'icon-check' : 'icon-alert';

    toast.className = bgClass + ' text-white px-4 py-3 rounded-2xl shadow-xl flex items-center gap-2.5 text-xs font-semibold pointer-events-auto transform translate-y-4 opacity-0 transition-all duration-300';
    toast.innerHTML = '<svg class="w-4 h-4 text-white flex-shrink-0"><use href="#' + iconId + '"/></svg><span>' + message + '</span>';

    container.appendChild(toast);

    requestAnimationFrame(() => {
      toast.classList.remove('translate-y-4', 'opacity-0');
    });

    setTimeout(() => {
      toast.classList.add('translate-y-4', 'opacity-0');
      setTimeout(() => toast.remove(), 300);
    }, 3200);
  }

  // 6.1. XÁC NHẬN / THAY ĐỔI TRẠNG THÁI THANH TOÁN (PAID / UNPAID)
  async function togglePaymentStatus(orderId, newPayStatus) {
    const badgeCell = document.getElementById('order-pay-badge-' + orderId);
    if (!badgeCell) return;
    try {
      const resp = await fetch('${pageContext.request.contextPath}/admin/orders', {
        method: 'POST',
        headers: {
          'X-Requested-With': 'XMLHttpRequest',
          'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8'
        },
        body: new URLSearchParams({
          action: 'updatePaymentStatus',
          orderId: orderId,
          paymentStatus: newPayStatus
        }).toString()
      });
      const data = await resp.json();
      if (data.success) {
        if (newPayStatus === 'PAID') {
          badgeCell.innerHTML = `
            <button type="button" onclick="togglePaymentStatus(\${orderId}, 'UNPAID')" title="Bấm để đổi sang Chưa TT" class="px-2.5 py-1 bg-green-100 hover:bg-green-200 text-green-700 rounded-full text-[11px] font-bold inline-flex items-center gap-1 cursor-pointer transition-colors">
              <span class="w-1.5 h-1.5 rounded-full bg-green-600"></span> Đã TT
            </button>`;
          showToast('Đã xác nhận thanh toán cho đơn hàng #' + orderId, 'success');
        } else {
          badgeCell.innerHTML = `
            <button type="button" onclick="togglePaymentStatus(\${orderId}, 'PAID')" title="Bấm để xác nhận Đã TT" class="px-2.5 py-1 bg-amber-100 hover:bg-amber-200 text-amber-700 rounded-full text-[11px] font-bold inline-flex items-center gap-1 cursor-pointer transition-colors">
              <span class="w-1.5 h-1.5 rounded-full bg-amber-500"></span> Chưa TT
            </button>`;
          showToast('Đã chuyển đơn hàng #' + orderId + ' sang Chưa thanh toán', 'info');
        }
      } else {
        showToast('Lỗi: ' + (data.message || 'Không thể cập nhật TT thanh toán'), 'error');
      }
    } catch (e) {
      console.error(e);
      showToast('Lỗi kết nối máy chủ', 'error');
    }
  }

  // 7. ĐIỀU PHỐI VẬN CHUYỂN (PHÂN TÍCH HÀ NỘI -> RANDOM SHIPPER HỆ THỐNG / NGOÀI HÀ NỘI -> ĐVVC THỨ 3)
  function openDispatchModal(orderId, orderCode, recipient, address, slot, isHanoi, regionName) {
    document.getElementById('dispatchOrderId').value = orderId;
    document.getElementById('dispatchOrderCodeDisplay').innerText = '#' + orderCode;
    document.getElementById('dispatchRecipientDisplay').innerText = recipient || 'Khách hàng';
    document.getElementById('dispatchAddressDisplay').innerText = address || 'Theo thông tin đơn';

    let slotText = '⚡ Hỏa tốc 1 - 2H';
    if (slot === 'SLOT_MORNING') slotText = '🌅 Buổi Sáng (08:30 - 11:30)';
    else if (slot === 'SLOT_AFTERNOON') slotText = '☀️ Buổi Chiều (14:00 - 17:00)';
    else if (slot === 'SLOT_EVENING') slotText = '🌙 Buổi Tối (18:30 - 20:30)';
    document.getElementById('dispatchSlotDisplay').innerText = slotText;

    const regionAlert = document.getElementById('dispatchRegionAnalysisAlert');
    const selectEl = document.getElementById('dispatchShipperSelect');
    const estEl = document.getElementById('dispatchEstimatedTimeInput');

    if (regionAlert) {
      if (isHanoi) {
        regionAlert.className = 'p-3 rounded-xl bg-sky-50 border border-sky-200 text-sky-900 text-[11px] flex items-center gap-2';
        regionAlert.innerHTML = '<span>📍 <strong>Khu vực Hà Nội:</strong> Hệ thống đề xuất điều phối ngẫu nhiên cho <strong>Shipper nội bộ Fruitables</strong> (giao hỏa tốc 45-90 phút).</span>';
        if (estEl) estEl.value = '[Nội thành Hà Nội] Giao hỏa tốc 45 - 90 phút';
      } else {
        regionAlert.className = 'p-3 rounded-xl bg-purple-50 border border-purple-200 text-purple-900 text-[11px] flex items-center gap-2';
        regionAlert.innerHTML = '<span>🚚 <strong>Ngoài phạm vi Hà Nội (' + (regionName || 'Ngoại tỉnh') + '):</strong> Hệ thống đề xuất bàn giao <strong>Đơn vị vận chuyển bên thứ 3</strong> (GHTK, GHN, Viettel Post, J&amp;T).</span>';
        if (estEl) estEl.value = '[Liên tỉnh - ' + (regionName || 'Ngoại tỉnh') + '] Giao lạnh 1 - 2 ngày';
      }
    }
    if (selectEl) {
      selectEl.value = 'AUTO';
    }

    const modal = document.getElementById('dispatchShipperModal');
    if (modal) {
      modal.classList.remove('hidden');
      modal.classList.add('flex');
    }
  }

  function closeDispatchModal() {
    const modal = document.getElementById('dispatchShipperModal');
    if (modal) {
      modal.classList.add('hidden');
      modal.classList.remove('flex');
    }
  }

  // 7.1. ĐIỀU PHỐI TỰ ĐỘNG 1 ĐƠN HÀNG TRỰC TIẾP TRÊN DÒNG
  async function autoDispatchSingleRow(orderId, orderCode, isHanoi, regionName, btn) {
    const originalHtml = btn ? btn.innerHTML : '';
    if (btn) {
      btn.disabled = true;
      btn.innerHTML = '<svg class="w-3.5 h-3.5 animate-spin inline-block"><use href="#icon-spinner"/></svg>';
    }
    try {
      const resp = await fetch('${pageContext.request.contextPath}/admin/orders/dispatch', {
        method: 'POST',
        headers: {
          'X-Requested-With': 'XMLHttpRequest',
          'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8'
        },
        body: new URLSearchParams({
          orderId: orderId,
          dispatchMode: 'AUTO',
          shipperId: 'AUTO'
        }).toString()
      });
      const data = await resp.json();
      if (data.success) {
        const row = document.getElementById('order-row-' + orderId);
        const hasEmail = row ? (row.getAttribute('data-has-email') === 'true') : false;
        updateRowStatusInPlace(orderId, 'SHIPPING', '${pageContext.request.contextPath}', hasEmail);

        const badgeCell = document.getElementById('order-status-badge-' + orderId);
        if (badgeCell && data.shipperName) {
          const icon = data.isThirdParty ? '🚚' : '🛵';
          badgeCell.innerHTML += '<div class="text-[10px] text-on-surface-variant font-medium mt-1 truncate max-w-[165px]">' + icon + ' ' + data.shipperName + '</div>';
        }
        showToast('Đơn #' + orderCode + ': ' + data.message, 'success');
      } else {
        showToast('Lỗi: ' + (data.message || 'Không thể điều phối'), 'error');
        if (btn) {
          btn.disabled = false;
          btn.innerHTML = originalHtml;
        }
      }
    } catch (e) {
      console.error(e);
      showToast('Lỗi kết nối khi điều phối đơn hàng', 'error');
      if (btn) {
        btn.disabled = false;
        btn.innerHTML = originalHtml;
      }
    }
  }

  // 7.2. DUYỆT NHANH & ĐIỀU PHỐI THEO HẠNG MỤC (CẬP NHẬT AJAX TẠI CHỖ)
  async function runQuickBatchAction(batchCategory, label, count) {
    if (!count || count <= 0) {
      showToast('Hiện không có đơn hàng nào thuộc hạng mục này cần xử lý.', 'error');
      return;
    }
    if (!confirm('Xác nhận thực hiện: "' + label + '" cho ' + count + ' đơn hàng?')) {
      return;
    }
    try {
      const resp = await fetch('${pageContext.request.contextPath}/admin/orders', {
        method: 'POST',
        headers: {
          'X-Requested-With': 'XMLHttpRequest',
          'Accept': 'application/json',
          'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8'
        },
        body: new URLSearchParams({
          action: 'quickBatchAction',
          batchCategory: batchCategory,
          keyword: orderFilterState.keyword || '',
          filterStatus: 'ALL',
          startDate: orderFilterState.startDate || '',
          endDate: orderFilterState.endDate || ''
        }).toString()
      });
      const data = await resp.json();
      if (data.success) {
        showToast(data.message || ('Đã xử lý ' + data.processedCount + ' đơn hàng!'), 'success');
        applyOrderFilter({});
      } else {
        showToast('Lỗi: ' + (data.message || 'Không thể xử lý hàng loạt'), 'error');
      }
    } catch (e) {
      console.error(e);
      showToast('Lỗi kết nối máy chủ khi xử lý hàng loạt', 'error');
    }
  }

  // 8. CHI TIẾT ĐƠN HÀNG (ORDER DETAILS MODAL)
  async function openOrderDetailModal(orderId) {
    const modal = document.getElementById('orderDetailModal');
    const loading = document.getElementById('modalLoadingState');
    const content = document.getElementById('modalContentState');
    if (!modal) return;

    modal.classList.remove('hidden');
    modal.classList.add('flex');
    loading.classList.remove('hidden');
    content.classList.add('hidden');

    try {
      const resp = await fetch('${pageContext.request.contextPath}/admin/orders?action=getDetail&orderId=' + orderId);
      if (!resp.ok) throw new Error('Không tìm thấy dữ liệu đơn hàng');
      const order = await resp.json();

      document.getElementById('modalOrderCode').innerText = '#' + (order.orderCode || order.id);
      document.getElementById('modalOrderCreatedAt').innerText = order.createdAt || '--';

      const printBtn = document.getElementById('modalPrintBtn');
      if (printBtn) {
        printBtn.href = '${pageContext.request.contextPath}/admin/orders/export-invoice?orderCode=' + (order.orderCode || '');
      }

      // Trạng thái đơn
      const badgeContainer = document.getElementById('modalOrderStatusBadge');
      let statusBadge = '';
      switch (order.status) {
        case 'PENDING': statusBadge = '<span class="px-2.5 py-1 bg-amber-50 text-amber-600 border border-amber-200 rounded-full text-xs font-bold inline-flex items-center gap-1"><span class="w-1.5 h-1.5 rounded-full bg-amber-500"></span> 1. Đã đặt hàng</span>'; break;
        case 'CONFIRMED': statusBadge = '<span class="px-2.5 py-1 bg-blue-50 text-blue-600 border border-blue-200 rounded-full text-xs font-bold inline-flex items-center gap-1"><span class="w-1.5 h-1.5 rounded-full bg-blue-500"></span> 2. Đã xác nhận</span>'; break;
        case 'PACKING': statusBadge = '<span class="px-2.5 py-1 bg-indigo-50 text-indigo-600 border border-indigo-200 rounded-full text-xs font-bold inline-flex items-center gap-1"><span class="w-1.5 h-1.5 rounded-full bg-indigo-500"></span> 3. Đóng gói & Lạnh</span>'; break;
        case 'SHIPPING': statusBadge = '<span class="px-2.5 py-1 bg-sky-100 text-sky-700 border border-sky-300 rounded-full text-xs font-bold animate-pulse inline-flex items-center gap-1"><span class="w-1.5 h-1.5 rounded-full bg-sky-500"></span> 4. Đang giao hàng</span>'; break;
        case 'DELIVERED': statusBadge = '<span class="px-2.5 py-1 bg-emerald-100 text-emerald-700 border border-emerald-300 rounded-full text-xs font-bold inline-flex items-center gap-1"><span class="w-1.5 h-1.5 rounded-full bg-emerald-500"></span> 5. Đã giao</span>'; break;
        case 'COMPLETED': statusBadge = '<span class="px-2.5 py-1 bg-green-100 text-green-800 border border-green-300 rounded-full text-xs font-bold inline-flex items-center gap-1"><span class="w-1.5 h-1.5 rounded-full bg-green-600"></span> Hoàn tất</span>'; break;
        case 'RETURNED': statusBadge = '<span class="px-2.5 py-1 bg-purple-100 text-purple-700 rounded-full text-xs font-bold inline-flex items-center gap-1"><span class="w-1.5 h-1.5 rounded-full bg-purple-600"></span> Đã hoàn hàng</span>'; break;
        case 'FAILED': statusBadge = '<span class="px-2.5 py-1 bg-rose-100 text-rose-700 rounded-full text-xs font-bold inline-flex items-center gap-1"><span class="w-1.5 h-1.5 rounded-full bg-rose-600"></span> Giao thất bại</span>'; break;
        case 'CANCELLED': statusBadge = '<span class="px-2.5 py-1 bg-red-100 text-red-700 rounded-full text-xs font-bold inline-flex items-center gap-1"><span class="w-1.5 h-1.5 rounded-full bg-red-600"></span> Đã hủy</span>'; break;
        default: statusBadge = '<span class="px-2.5 py-1 bg-gray-100 text-gray-700 rounded-full text-xs font-bold">' + (order.status || '') + '</span>';
      }
      badgeContainer.innerHTML = statusBadge;

      // Khách hàng
      const isMember = (order.userId != null && order.userId > 0);
      const custBadge = document.getElementById('modalCustomerTypeBadge');
      custBadge.innerText = isMember ? 'Thành viên Fruitables' : 'Khách vãng lai';
      custBadge.className = isMember ? 'text-[10px] px-2 py-0.5 rounded-full font-bold bg-emerald-100 text-emerald-800' : 'text-[10px] px-2 py-0.5 rounded-full font-bold bg-slate-100 text-slate-700';

      document.getElementById('modalRecipientName').innerText = order.recipientName || 'Khách vãng lai';
      document.getElementById('modalRecipientPhoneText').innerText = order.phone || '--';
      document.getElementById('modalRecipientEmail').innerText = order.customerEmail || '--';
      document.getElementById('modalShippingAddressText').innerText = order.shippingAddress || '--';

      const notesBox = document.getElementById('modalNotesContainer');
      if (order.orderNotes && order.orderNotes.trim() !== '') {
        notesBox.classList.remove('hidden');
        document.getElementById('modalOrderNotes').innerText = order.orderNotes;
      } else {
        notesBox.classList.add('hidden');
      }

      const cancelBox = document.getElementById('modalCancelReasonContainer');
      const cancelText = document.getElementById('modalCancelReasonText');
      if (cancelBox && cancelText) {
        if (order.status === 'CANCELLED' || (order.cancelReason && order.cancelReason.trim() !== '')) {
          cancelBox.classList.remove('hidden');
          cancelText.innerText = (order.cancelReason && order.cancelReason.trim() !== '')
            ? order.cancelReason
            : 'Không có lý do cụ thể';
        } else {
          cancelBox.classList.add('hidden');
        }
      }

      // Vận chuyển & Shipper
      let slotLabel = '⚡ Hỏa tốc 1 - 2H';
      if (order.deliverySlot === 'SLOT_MORNING') slotLabel = '🌅 Buổi Sáng (08:30 - 11:30)';
      else if (order.deliverySlot === 'SLOT_AFTERNOON') slotLabel = '☀️ Buổi Chiều (14:00 - 17:00)';
      else if (order.deliverySlot === 'SLOT_EVENING') slotLabel = '🌙 Buổi Tối (18:30 - 20:30)';
      document.getElementById('modalDeliverySlotBadge').innerText = slotLabel;

      if (order.shipper) {
        document.getElementById('modalShipperName').innerText = order.shipper.fullName || '--';
        document.getElementById('modalShipperPhone').innerText = order.shipper.phone || '--';
        document.getElementById('modalShipperPlate').innerText = order.shipper.vehiclePlate || '--';
      } else {
        document.getElementById('modalShipperName').innerText = 'Chưa phân công';
        document.getElementById('modalShipperPhone').innerText = '--';
        document.getElementById('modalShipperPlate').innerText = '--';
      }
      document.getElementById('modalTrackingNumber').innerText = order.trackingNumber || 'Chưa phát sinh';
      document.getElementById('modalEstimatedDelivery').innerText = order.estimatedDeliveryTime || 'Đang cập nhật';

      // Sản phẩm
      const tbody = document.getElementById('modalProductItemsTable');
      tbody.innerHTML = '';
      const items = order.details || [];
      document.getElementById('modalTotalItemCount').innerText = items.length;

      const fmt = new Intl.NumberFormat('vi-VN');

      const ctxPath = '${pageContext.request.contextPath}';
      items.forEach(it => {
        const tr = document.createElement('tr');
        tr.className = 'hover:bg-surface-container-low/50 transition-colors';
        const pName = it.productName || 'Sản phẩm';
        const pId = it.productId || '';
        const pPrice = fmt.format(it.price || 0);
        const pQty = it.quantity || 1;
        const pSub = fmt.format(it.subTotal || 0);
        // Build image URL: if productImageUrl is an absolute URL (http/https) use it directly, otherwise prefix context path
        const rawImg = (it.productImageUrl || '').replace(/^\/Fruitables-Web-App(?=\/)/, '');
        const fallbackImg = ctxPath + '/assets/uploads/no-image.svg';
        const imgUrl = rawImg.startsWith('http') ? rawImg : (rawImg ? ctxPath + (rawImg.startsWith('/') ? '' : '/') + rawImg : fallbackImg);
        tr.innerHTML = '<td class="py-3 px-4 flex items-center gap-3">' +
            '<img src="' + imgUrl + '" alt="' + pName + '" class="w-10 h-10 object-cover rounded-lg border border-outline-variant bg-white flex-shrink-0" onerror="this.onerror=null;this.src=\'' + fallbackImg + '\'">' +
            '<div>' +
              '<div class="font-bold text-on-surface text-xs">' + pName + '</div>' +
              '<div class="text-[10px] text-on-surface-variant font-mono">Mã SP: #' + pId + '</div>' +
            '</div>' +
          '</td>' +
          '<td class="py-3 px-4 text-right font-medium">' + pPrice + ' ₫</td>' +
          '<td class="py-3 px-4 text-center font-bold text-primary">x' + pQty + '</td>' +
          '<td class="py-3 px-4 text-right font-bold text-on-surface">' + pSub + ' ₫</td>';
        tbody.appendChild(tr);
      });

      // Tài chính
      document.getElementById('modalPaymentMethod').innerText = order.paymentMethod || 'COD';
      const isPaid = (order.paymentStatus === 'PAID' || order.status === 'COMPLETED' || order.status === 'DELIVERED');
      document.getElementById('modalPaymentStatusBadge').innerHTML = isPaid 
        ? '<span class="px-2 py-0.5 bg-green-100 text-green-700 rounded-full text-[11px] font-bold inline-flex items-center gap-1"><span class="w-1.5 h-1.5 rounded-full bg-green-600"></span> Đã thanh toán</span>'
        : '<span class="px-2 py-0.5 bg-amber-100 text-amber-700 rounded-full text-[11px] font-bold inline-flex items-center gap-1"><span class="w-1.5 h-1.5 rounded-full bg-amber-500"></span> Chưa thanh toán</span>';

      const subTotalSum = items.reduce((acc, cur) => acc + (cur.subTotal || 0), 0);
      document.getElementById('modalSubtotalAmount').innerText = fmt.format(subTotalSum > 0 ? subTotalSum : (order.totalAmount || 0)) + ' ₫';
      document.getElementById('modalShippingFee').innerText = fmt.format(order.shippingFee || 0) + ' ₫';

      const shipDiscRow = document.getElementById('modalShippingDiscountRow');
      if (order.shippingDiscount && order.shippingDiscount > 0) {
        shipDiscRow.classList.remove('hidden');
        document.getElementById('modalShippingDiscount').innerText = '-' + fmt.format(order.shippingDiscount) + ' ₫';
      } else {
        shipDiscRow.classList.add('hidden');
      }

      const ptsDiscRow = document.getElementById('modalPointsDiscountRow');
      if (order.pointsDiscount && order.pointsDiscount > 0) {
        ptsDiscRow.classList.remove('hidden');
        document.getElementById('modalPointsDiscount').innerText = '-' + fmt.format(order.pointsDiscount) + ' ₫ (' + (order.usedPoints || 0) + ' điểm)';
      } else {
        ptsDiscRow.classList.add('hidden');
      }

      document.getElementById('modalGrandTotal').innerText = fmt.format(order.totalAmount || 0) + ' ₫';

      loading.classList.add('hidden');
      content.classList.remove('hidden');
    } catch (e) {
      console.error('Error loading order details:', e);
      loading.innerHTML = '<div class="text-rose-600 font-medium text-center">Không thể tải thông tin chi tiết đơn hàng.<br><span class="text-xs text-on-surface-variant">' + e.message + '</span></div>';
    }
  }

  function closeOrderDetailModal() {
    const modal = document.getElementById('orderDetailModal');
    if (modal) {
      modal.classList.add('hidden');
      modal.classList.remove('flex');
    }
  }
</script>

<!-- MODAL ĐIỀU PHỐI VẬN CHUYỂN (SHIPPER HỆ THỐNG HÀ NỘI & ĐVVC BÊN THỨ 3 NGOẠI TỈNH) -->
<div id="dispatchShipperModal" class="fixed inset-0 z-50 bg-slate-900/60 backdrop-blur-sm hidden items-center justify-center p-4 transition-opacity">
  <div class="bg-surface-container-lowest rounded-2xl max-w-md w-full p-6 shadow-2xl border border-outline-variant transform transition-transform">
    <div class="flex items-center justify-between pb-3 border-b border-surface-variant">
      <div class="flex items-center gap-2">
        <span class="w-8 h-8 rounded-full bg-amber-500/20 text-amber-600 flex items-center justify-center font-bold text-sm">
          <svg class="w-4 h-4"><use href="#icon-shipper"/></svg>
        </span>
        <h3 class="font-headline-md text-base text-on-surface font-bold">Điều Phối Vận Chuyển Đơn Hàng</h3>
      </div>
      <button type="button" onclick="closeDispatchModal()" class="text-on-surface-variant hover:text-on-surface p-1 rounded-lg">
        <svg class="w-4 h-4"><use href="#icon-close"/></svg>
      </button>
    </div>

    <form action="${pageContext.request.contextPath}/admin/orders/dispatch" method="POST" class="mt-4 space-y-4">
      <input type="hidden" name="orderId" id="dispatchOrderId" value="">

      <!-- Thông tin tóm tắt đơn -->
      <div class="p-3.5 rounded-xl bg-surface-container/60 border border-outline-variant space-y-2 text-xs">
        <div class="flex justify-between">
          <span class="text-on-surface-variant">Mã đơn hàng:</span>
          <span class="font-bold text-primary" id="dispatchOrderCodeDisplay">--</span>
        </div>
        <div class="flex justify-between">
          <span class="text-on-surface-variant">Người nhận:</span>
          <span class="font-semibold text-on-surface" id="dispatchRecipientDisplay">--</span>
        </div>
        <div class="flex justify-between">
          <span class="text-on-surface-variant">Khung giờ:</span>
          <span class="font-bold text-amber-600" id="dispatchSlotDisplay">--</span>
        </div>
        <div class="pt-1 border-t border-surface-variant text-[11px] text-on-surface-variant" id="dispatchAddressDisplay">
          --
        </div>
      </div>

      <!-- Khung báo kết quả phân tích địa chỉ Hà Nội hay Ngoại tỉnh -->
      <div id="dispatchRegionAnalysisAlert" class="p-3 rounded-xl bg-sky-50 border border-sky-200 text-sky-800 text-[11px] flex items-center gap-2">
        <span>Phân tích địa chỉ: Tự động phân luồng Hà Nội / Ngoại tỉnh</span>
      </div>

      <div>
        <label class="block text-xs font-bold text-on-surface mb-1.5">Phương thức &amp; Đơn vị Vận chuyển <span class="text-red-500">*</span></label>
        <select name="shipperId" id="dispatchShipperSelect" required class="w-full px-3 py-2.5 rounded-xl border border-outline-variant bg-surface-container-low text-xs font-medium focus:border-primary outline-none">
          <option value="AUTO" selected>⚡ Tự động theo khu vực (Hà Nội &rarr; Random Shipper / Ngoài HN &rarr; ĐVVC thứ 3)</option>
          <optgroup label="🛵 Đội ngũ Shipper hệ thống Fruitables (Khu vực Hà Nội)">
            <c:forEach var="s" items="${shippers}">
              <option value="${s.id}">
                ${s.status == 'AVAILABLE' ? '🟢 Sẵn sàng' : '🟡 Đang bận'} - ${s.fullName} (${s.phone} - ${s.vehiclePlate})
              </option>
            </c:forEach>
          </optgroup>
          <optgroup label="🚚 Đơn vị vận chuyển bên thứ 3 (Ngoài phạm vi Hà Nội)">
            <option value="3PL:GHTK">🚚 Giao Hàng Tiết Kiệm (GHTK Cold-Chain)</option>
            <option value="3PL:GHN">🚚 Giao Hàng Nhanh (GHN Express)</option>
            <option value="3PL:VTP">🚚 Viettel Post (ViettelPost Cold-Chain)</option>
            <option value="3PL:JNT">🚚 J&amp;T Express (J&amp;T Fresh)</option>
          </optgroup>
        </select>
      </div>

      <div>
        <label class="block text-xs font-bold text-on-surface mb-1.5">Thời gian dự kiến giao đến:</label>
        <input type="text" name="estimatedTime" id="dispatchEstimatedTimeInput" value="Giao trong 45 - 60 phút" placeholder="Ví dụ: Giao trước 11:30..."
               class="w-full px-3 py-2 rounded-xl border border-outline-variant bg-surface-container-low text-xs focus:border-primary outline-none">
      </div>

      <div class="flex items-center justify-end gap-2 pt-3 border-t border-surface-variant">
        <button type="button" onclick="closeDispatchModal()" class="px-4 py-2 text-xs font-semibold text-on-surface-variant hover:bg-surface-container rounded-xl">
          Hủy bỏ
        </button>
        <button type="submit" class="px-5 py-2 text-xs font-bold bg-amber-500 hover:bg-amber-600 text-white rounded-xl shadow-md flex items-center gap-1.5">
          <svg class="w-4 h-4 text-white"><use href="#icon-send"/></svg> Xác nhận Điều phối
        </button>
      </div>
    </form>
  </div>
</div>

<!-- MODAL CHI TIẾT ĐƠN HÀNG (ORDER DETAILS MODAL) -->
<div id="orderDetailModal" class="fixed inset-0 z-50 bg-slate-900/60 backdrop-blur-sm hidden items-center justify-center p-4 transition-opacity">
  <div class="bg-surface-container-lowest rounded-2xl max-w-4xl w-full max-h-[90vh] flex flex-col shadow-2xl border border-outline-variant overflow-hidden">
    <!-- Header Modal -->
    <div class="flex items-center justify-between px-6 py-4 border-b border-surface-variant bg-surface-container-low">
      <div class="flex items-center gap-3">
        <span class="w-10 h-10 rounded-xl bg-primary/10 text-primary flex items-center justify-center font-bold">
          <svg class="w-5 h-5"><use href="#icon-order"/></svg>
        </span>
        <div>
          <div class="flex items-center gap-2.5 flex-wrap">
            <h3 class="font-headline-md text-base text-on-surface font-bold">Chi tiết đơn hàng <span id="modalOrderCode" class="text-primary">--</span></h3>
            <span id="modalOrderStatusBadge"></span>
          </div>
          <p class="text-xs text-on-surface-variant mt-0.5">Thời gian đặt hàng: <span id="modalOrderCreatedAt" class="font-medium text-on-surface">--</span></p>
        </div>
      </div>
      <div class="flex items-center gap-2">
        <a id="modalPrintBtn" href="#" target="_blank" class="px-3 py-1.5 rounded-xl border border-outline-variant bg-surface hover:bg-surface-container text-on-surface text-xs font-semibold flex items-center gap-1.5 transition-colors" title="In hoá đơn đơn hàng">
          <svg class="w-4 h-4 text-primary"><use href="#icon-print"/></svg>
          <span>In hóa đơn</span>
        </a>
        <button type="button" onclick="closeOrderDetailModal()" class="text-on-surface-variant hover:text-on-surface p-1.5 rounded-xl hover:bg-surface-container transition-colors" title="Đóng">
          <svg class="w-5 h-5"><use href="#icon-close"/></svg>
        </button>
      </div>
    </div>

    <!-- Body Modal (Scrollable) -->
    <div class="p-6 overflow-y-auto space-y-6 flex-1 text-xs">
      <!-- Loading State -->
      <div id="modalLoadingState" class="py-16 flex flex-col items-center justify-center text-on-surface-variant">
        <svg class="w-8 h-8 animate-spin text-primary mb-3"><use href="#icon-spinner"/></svg>
        <p class="font-medium">Đang tải thông tin chi tiết đơn hàng...</p>
      </div>

      <!-- Content State -->
      <div id="modalContentState" class="hidden space-y-6">
        <!-- Lý do hủy đơn (hiển thị khi đơn bị hủy) -->
        <div id="modalCancelReasonContainer" class="hidden p-4 rounded-xl bg-red-50 border border-red-200 text-red-900 flex items-start gap-3">
          <svg class="w-5 h-5 text-red-600 flex-shrink-0 mt-0.5"><use href="#icon-alert"/></svg>
          <div class="space-y-1 flex-1">
            <div class="font-bold text-xs text-red-700 uppercase tracking-wider">Đơn hàng đã bị hủy</div>
            <div class="text-xs">
              <span class="text-red-700/80">Lý do hủy đơn: </span>
              <strong id="modalCancelReasonText" class="text-red-900">--</strong>
            </div>
          </div>
        </div>

        <!-- 2 Cards: Thông tin khách hàng & Thông tin vận chuyển -->
        <div class="grid grid-cols-1 md:grid-cols-2 gap-4">
          <!-- Thẻ Người nhận -->
          <div class="bg-surface-container-low/60 rounded-xl p-4 border border-outline-variant space-y-2.5">
            <div class="flex items-center justify-between pb-2 border-b border-surface-variant">
              <span class="font-bold text-on-surface text-xs flex items-center gap-1.5">
                <svg class="w-4 h-4 text-primary"><use href="#icon-customer"/></svg>
                Thông tin người nhận
              </span>
              <span id="modalCustomerTypeBadge" class="text-[10px] px-2 py-0.5 rounded-full font-bold"></span>
            </div>
            <div class="space-y-1.5">
              <div class="flex justify-between">
                <span class="text-on-surface-variant">Họ và tên:</span>
                <span id="modalRecipientName" class="font-bold text-on-surface">--</span>
              </div>
              <div class="flex justify-between">
                <span class="text-on-surface-variant">Số điện thoại:</span>
                <span id="modalRecipientPhone" class="font-semibold text-primary flex items-center gap-1">
                  <svg class="w-3 h-3"><use href="#icon-phone"/></svg>
                  <span id="modalRecipientPhoneText">--</span>
                </span>
              </div>
              <div class="flex justify-between">
                <span class="text-on-surface-variant">Email:</span>
                <span id="modalRecipientEmail" class="text-on-surface font-medium">--</span>
              </div>
              <div class="pt-1.5 border-t border-surface-variant">
                <span class="text-on-surface-variant block mb-1">Địa chỉ giao hàng:</span>
                <p id="modalShippingAddress" class="text-on-surface font-medium leading-relaxed flex items-start gap-1">
                  <svg class="w-3.5 h-3.5 text-rose-500 flex-shrink-0 mt-0.5"><use href="#icon-location"/></svg>
                  <span id="modalShippingAddressText">--</span>
                </p>
              </div>
              <div id="modalNotesContainer" class="pt-1.5 border-t border-surface-variant hidden">
                <span class="text-on-surface-variant block mb-1">Ghi chú của khách:</span>
                <p id="modalOrderNotes" class="italic text-amber-700 bg-amber-50 p-2 rounded-lg border border-amber-200">--</p>
              </div>
            </div>
          </div>

          <!-- Thẻ Giao nhận & Shipper -->
          <div class="bg-surface-container-low/60 rounded-xl p-4 border border-outline-variant space-y-2.5">
            <div class="flex items-center justify-between pb-2 border-b border-surface-variant">
              <span class="font-bold text-on-surface text-xs flex items-center gap-1.5">
                <svg class="w-4 h-4 text-amber-600"><use href="#icon-delivery"/></svg>
                Vận chuyển & Điều phối
              </span>
              <span id="modalDeliverySlotBadge" class="text-[10px] px-2 py-0.5 rounded-full font-bold bg-amber-100 text-amber-800">--</span>
            </div>
            <div class="space-y-1.5">
              <div class="flex justify-between">
                <span class="text-on-surface-variant">Shipper phụ trách:</span>
                <span id="modalShipperName" class="font-bold text-on-surface">--</span>
              </div>
              <div class="flex justify-between">
                <span class="text-on-surface-variant">SĐT Shipper:</span>
                <span id="modalShipperPhone" class="font-semibold text-on-surface">--</span>
              </div>
              <div class="flex justify-between">
                <span class="text-on-surface-variant">Biển số xe:</span>
                <span id="modalShipperPlate" class="text-on-surface">--</span>
              </div>
              <div class="flex justify-between">
                <span class="text-on-surface-variant">Mã vận đơn:</span>
                <span id="modalTrackingNumber" class="font-mono text-primary font-bold">--</span>
              </div>
              <div class="flex justify-between">
                <span class="text-on-surface-variant">Dự kiến giao:</span>
                <span id="modalEstimatedDelivery" class="text-on-surface font-medium">--</span>
              </div>
            </div>
          </div>
        </div>

        <!-- Bảng danh sách sản phẩm trong đơn -->
        <div class="rounded-xl border border-outline-variant overflow-hidden">
          <div class="bg-surface-container-low px-4 py-2.5 border-b border-surface-variant font-bold text-on-surface flex items-center justify-between">
            <span class="flex items-center gap-1.5">
              <svg class="w-4 h-4 text-primary"><use href="#icon-inventory"/></svg>
              Danh sách sản phẩm trong đơn (<span id="modalTotalItemCount">0</span> món)
            </span>
          </div>
          <div class="overflow-x-auto">
            <table class="w-full text-left text-xs">
              <thead class="bg-surface-container-lowest border-b border-surface-variant text-on-surface-variant uppercase text-[10px] tracking-wider">
                <tr>
                  <th class="py-2.5 px-4">Sản phẩm</th>
                  <th class="py-2.5 px-4 text-right">Đơn giá</th>
                  <th class="py-2.5 px-4 text-center">Số lượng</th>
                  <th class="py-2.5 px-4 text-right">Thành tiền</th>
                </tr>
              </thead>
              <tbody id="modalProductItemsTable" class="divide-y divide-surface-variant">
                <!-- Dynamic items -->
              </tbody>
            </table>
          </div>
        </div>

        <!-- Tóm tắt thanh toán & Tài chính -->
        <div class="grid grid-cols-1 md:grid-cols-2 gap-4 items-end">
          <!-- Thông tin phương thức & trạng thái thanh toán -->
          <div class="bg-surface-container-low/40 rounded-xl p-4 border border-outline-variant space-y-2">
            <div class="text-xs font-bold text-on-surface">Thông tin thanh toán</div>
            <div class="flex justify-between items-center text-xs">
              <span class="text-on-surface-variant">Hình thức thanh toán:</span>
              <span id="modalPaymentMethod" class="font-bold text-on-surface">--</span>
            </div>
            <div class="flex justify-between items-center text-xs">
              <span class="text-on-surface-variant">Trạng thái thanh toán:</span>
              <span id="modalPaymentStatusBadge">--</span>
            </div>
          </div>

          <!-- Chi tiết cộng trừ tiền -->
          <div class="bg-surface-container-low/40 rounded-xl p-4 border border-outline-variant space-y-2 text-xs">
            <div class="flex justify-between text-on-surface-variant">
              <span>Tạm tính tiền hàng:</span>
              <span id="modalSubtotalAmount" class="font-semibold text-on-surface">--</span>
            </div>
            <div class="flex justify-between text-on-surface-variant">
              <span>Phí vận chuyển:</span>
              <span id="modalShippingFee">--</span>
            </div>
            <div id="modalShippingDiscountRow" class="flex justify-between text-emerald-700 hidden">
              <span>Giảm phí vận chuyển:</span>
              <span id="modalShippingDiscount">--</span>
            </div>
            <div id="modalPointsDiscountRow" class="flex justify-between text-emerald-700 hidden">
              <span>Giảm điểm thưởng:</span>
              <span id="modalPointsDiscount">--</span>
            </div>
            <div class="pt-2 border-t border-surface-variant flex justify-between items-center">
              <span class="font-bold text-sm text-on-surface">Tổng thanh toán:</span>
              <span id="modalGrandTotal" class="font-bold text-lg text-emerald-600">--</span>
            </div>
          </div>
        </div>
      </div>
    </div>

    <!-- Footer Modal -->
    <div class="px-6 py-3 bg-surface-container-low border-t border-surface-variant flex items-center justify-between">
      <div class="text-xs text-on-surface-variant flex items-center gap-1.5">
        <svg class="w-3.5 h-3.5 text-primary"><use href="#icon-info"/></svg>
        <span>Fruitables Express & Fresh Delivery System</span>
      </div>
      <button type="button" onclick="closeOrderDetailModal()" class="px-5 py-2 text-xs font-bold bg-surface-container hover:bg-surface-container-high text-on-surface rounded-xl border border-outline-variant transition-colors">
        Đóng
      </button>
    </div>
  </div>
</div>
</body>
</html>