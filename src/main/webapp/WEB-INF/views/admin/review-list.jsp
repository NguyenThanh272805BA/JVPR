<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib prefix="c" uri="http://java.sun.com/jsp/jstl/core" %>
<%@ taglib prefix="fmt" uri="http://java.sun.com/jsp/jstl/fmt" %>
<!DOCTYPE html>
<html class="light" lang="vi">
<head>
  <meta charset="utf-8"/>
  <meta content="width=device-width, initial-scale=1.0" name="viewport"/>
  <title>Đánh Giá & Trợ Lý AI Phản Hồi - Fruitables Admin</title>
  <link rel="stylesheet" href="${pageContext.request.contextPath}/assets/web/css/style.css">
  <script src="https://cdn.tailwindcss.com?plugins=forms,container-queries"></script>
  <script src="${pageContext.request.contextPath}/assets/web/js/tailwind-config.js"></script>
  <link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Material+Symbols+Outlined:opsz,wght,FILL,GRAD@20..48,100..700,0..1,-50..200" />
</head>
<body class="bg-background text-on-surface font-body-md flex h-screen overflow-hidden">

<!-- SIDEBAR CHUẨN ĐỒNG BỘ -->
<jsp:include page="/WEB-INF/views/components/admin-sidebar.jsp" />

<main class="flex-1 flex flex-col h-screen overflow-hidden">
  <!-- TOP HEADER -->
  <header class="h-20 bg-surface flex items-center justify-between px-6 shadow-sm z-10 flex-shrink-0 border-b border-surface-variant">
    <div class="flex items-center gap-3">
      <div class="w-10 h-10 rounded-xl bg-primary/10 text-primary flex items-center justify-center">
        <span class="material-symbols-outlined text-2xl">rate_review</span>
      </div>
      <div>
        <h1 class="text-lg font-bold text-on-surface flex items-center gap-2">
          Quản Lý Đánh Giá &amp; AI Phản Hồi Tự Động
        </h1>
        <p class="text-xs text-on-surface-variant">Hệ thống phân tích cảm xúc, lọc đánh giá thông minh &amp; phản hồi CSKH</p>
      </div>
    </div>
    <div class="flex items-center gap-4">
      <span class="font-label-bold text-sm"><c:out value="${sessionScope.USERMODEL.fullName != null ? sessionScope.USERMODEL.fullName : 'Admin'}"/></span>
      <a href="${pageContext.request.contextPath}/logout" class="p-2 text-error hover:bg-error-container rounded-full" title="Đăng xuất">
        <span class="material-symbols-outlined">logout</span>
      </a>
    </div>
  </header>

  <!-- NỘI DUNG CUỘN -->
  <div id="reviewsScrollContainer" class="flex-1 overflow-y-auto p-6 md:p-8 space-y-6">

    <!-- THẺ THỐNG KÊ NHANH TOÀN HỆ THỐNG -->
    <div id="kpiStatsContainer" class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-5 gap-4">
      <div class="bg-surface-container-lowest p-4 rounded-2xl border border-outline-variant shadow-sm flex items-center justify-between">
        <div>
          <span class="text-xs text-on-surface-variant font-medium">Tổng Đánh Giá Thu Thập</span>
          <div class="text-2xl font-black text-on-surface mt-1">${countAll}</div>
          <span class="text-[11px] text-primary font-bold">TB toàn shop: ${overallAvgRating} ⭐</span>
        </div>
        <div class="w-11 h-11 rounded-xl bg-slate-100 text-slate-700 flex items-center justify-center">
          <span class="material-symbols-outlined text-2xl">reviews</span>
        </div>
      </div>

      <div class="bg-surface-container-lowest p-4 rounded-2xl border border-outline-variant shadow-sm flex items-center justify-between">
        <div>
          <span class="text-xs text-emerald-600 font-bold uppercase tracking-wider">Tích Cực (Hài lòng)</span>
          <div class="text-2xl font-black text-emerald-700 mt-1">${countPositive}</div>
          <span class="text-[11px] text-emerald-600 font-semibold">${excellentProductsCount} SP đạt chuẩn xuất sắc</span>
        </div>
        <div class="w-11 h-11 rounded-xl bg-emerald-50 text-emerald-600 flex items-center justify-center">
          <span class="material-symbols-outlined text-2xl">sentiment_very_satisfied</span>
        </div>
      </div>

      <div class="bg-surface-container-lowest p-4 rounded-2xl border border-amber-300 bg-amber-50/30 shadow-sm flex items-center justify-between">
        <div>
          <span class="text-xs text-amber-700 font-bold uppercase tracking-wider">Tiêu Cực (Cần CSKH)</span>
          <div class="text-2xl font-black text-amber-800 mt-1">${countNegative}</div>
          <span class="text-[11px] text-amber-700 font-semibold">Chưa phản hồi: <strong>${countUnreplied}</strong></span>
        </div>
        <div class="w-11 h-11 rounded-xl bg-amber-100 text-amber-700 flex items-center justify-center">
          <span class="material-symbols-outlined text-2xl">sentiment_very_dissatisfied</span>
        </div>
      </div>

      <div class="bg-surface-container-lowest p-4 rounded-2xl border border-outline-variant shadow-sm flex items-center justify-between">
        <div>
          <span class="text-xs text-on-surface-variant font-medium">Trung Tính / Thắc Mắc</span>
          <div class="text-2xl font-black text-on-surface mt-1">${countNeutral}</div>
          <span class="text-[11px] text-blue-600 font-semibold">Đã có AI tư vấn tự động</span>
        </div>
        <div class="w-11 h-11 rounded-xl bg-blue-50 text-blue-600 flex items-center justify-center">
          <span class="material-symbols-outlined text-2xl">sentiment_neutral</span>
        </div>
      </div>

      <div class="bg-surface-container-lowest p-4 rounded-2xl border border-rose-200 bg-rose-50/30 shadow-sm flex items-center justify-between">
        <div>
          <span class="text-xs text-rose-700 font-bold uppercase tracking-wider">SP Cần Kiểm Soát</span>
          <div class="text-2xl font-black text-rose-700 mt-1">${criticalProductsCount} / ${totalAnalyzedProducts}</div>
          <span class="text-[11px] text-rose-600 font-semibold">Phân tích theo từng mặt hàng</span>
        </div>
        <div class="w-11 h-11 rounded-xl bg-rose-100 text-rose-600 flex items-center justify-center">
          <span class="material-symbols-outlined text-2xl">analytics</span>
        </div>
      </div>
    </div>

    <!-- BẢNG TỔNG HỢP & PHÂN TÍCH CHẤT LƯỢNG ĐÁNH GIÁ THEO TỪNG SẢN PHẨM (CÓ LỌC NHANH TẠI CHỖ & THU GỌN) -->
    <div class="bg-surface-container-lowest rounded-2xl border border-outline-variant shadow-sm overflow-hidden">
      <div class="px-6 py-4 bg-surface-container-low border-b border-surface-variant flex flex-wrap items-center justify-between gap-3">
        <div class="flex items-center gap-2.5">
          <span class="w-9 h-9 rounded-xl bg-primary/10 text-primary flex items-center justify-center">
            <span class="material-symbols-outlined text-xl">insights</span>
          </span>
          <div>
            <h2 class="text-sm font-bold text-on-surface flex items-center gap-2 flex-wrap">
              <span>Bảng Tổng Hợp &amp; Phân Tích Đánh Giá Theo Từng Sản Phẩm</span>
              <span class="px-2.5 py-0.5 rounded-full bg-primary/10 text-primary text-[11px] font-bold">
                ${totalAnalyzedProducts} sản phẩm (${countAll} lượt đánh giá)
              </span>
              <span class="px-2 py-0.5 rounded-full bg-purple-100 text-purple-800 text-[10px] font-bold border border-purple-200">
                Chỉ Admin / Nhân viên thấy
              </span>
            </h2>
            <p class="text-[11px] text-on-surface-variant mt-0.5">
              Lọc nhanh sản phẩm ngay tại chỗ (không tải lại trang) hoặc bấm <strong>Xem</strong> để lọc danh sách bình luận bên dưới
            </p>
          </div>
        </div>
        <button type="button" id="toggleSummaryPanelBtn" onclick="toggleSummaryPanel()"
                class="px-3 py-1.5 rounded-xl bg-white hover:bg-surface-container text-on-surface border border-outline-variant text-xs font-bold flex items-center gap-1 cursor-pointer transition-colors">
          <span class="material-symbols-outlined text-sm" id="toggleSummaryIcon">expand_less</span>
          <span id="toggleSummaryLabel">Thu gọn</span>
        </button>
      </div>

      <div id="productSummaryPanelBody">
        <!-- Bộ lọc tức thì cho bảng phân tích sản phẩm (Client-side Instant Filter) -->
        <div class="px-6 py-3 bg-white border-b border-surface-variant flex flex-wrap items-center justify-between gap-3">
          <div class="flex items-center gap-1.5 flex-wrap">
            <button type="button" data-quality-filter="ALL" onclick="setSummaryQualityFilter('ALL')"
                    class="summary-q-btn px-3 py-1 rounded-lg text-[11px] font-bold bg-primary text-white shadow-2xs cursor-pointer transition-all">
              Tất cả (${totalAnalyzedProducts})
            </button>
            <button type="button" data-quality-filter="ATTENTION" onclick="setSummaryQualityFilter('ATTENTION')"
                    class="summary-q-btn px-3 py-1 rounded-lg text-[11px] font-bold bg-rose-50 hover:bg-rose-100 text-rose-700 border border-rose-200 cursor-pointer transition-all">
              ⚠️ Cần kiểm tra / Theo dõi (${criticalProductsCount})
            </button>
            <button type="button" data-quality-filter="EXCELLENT" onclick="setSummaryQualityFilter('EXCELLENT')"
                    class="summary-q-btn px-3 py-1 rounded-lg text-[11px] font-bold bg-emerald-50 hover:bg-emerald-100 text-emerald-700 border border-emerald-200 cursor-pointer transition-all">
              🏆 Xuất sắc (${excellentProductsCount})
            </button>
            <button type="button" data-quality-filter="GOOD" onclick="setSummaryQualityFilter('GOOD')"
                    class="summary-q-btn px-3 py-1 rounded-lg text-[11px] font-bold bg-sky-50 hover:bg-sky-100 text-sky-700 border border-sky-200 cursor-pointer transition-all">
              ✅ Ổn định
            </button>
          </div>

          <div class="flex items-center gap-2 flex-wrap">
            <div class="relative">
              <span class="material-symbols-outlined absolute left-2.5 top-1/2 -translate-y-1/2 text-on-surface-variant text-sm">search</span>
              <input type="text" id="summarySearchInput" oninput="filterSummaryRows()"
                     placeholder="Tìm nhanh sản phẩm, từ khóa khen/chê..."
                     class="pl-8 pr-3 py-1.5 text-xs rounded-xl bg-surface-container border border-outline-variant focus:border-primary outline-none w-56">
            </div>
            <select id="summarySortSelect" onchange="sortSummaryRows()"
                    class="px-3 py-1.5 text-xs font-semibold rounded-xl bg-surface-container border border-outline-variant focus:border-primary outline-none cursor-pointer">
              <option value="neg_desc">Tiêu cực nhiều nhất</option>
              <option value="rating_asc">Điểm sao: Thấp → Cao</option>
              <option value="rating_desc">Điểm sao: Cao → Thấp</option>
              <option value="reviews_desc">Nhiều đánh giá nhất</option>
            </select>
          </div>
        </div>

        <div class="overflow-x-auto max-h-[380px] overflow-y-auto">
          <table class="w-full text-left text-xs border-collapse">
            <thead class="bg-surface-container-low/80 text-on-surface-variant uppercase font-label-bold tracking-wider border-b border-surface-variant sticky top-0 z-10 backdrop-blur-sm">
              <tr>
                <th class="py-3 px-4">Sản phẩm &amp; Danh mục</th>
                <th class="py-3 px-4 text-center">Điểm Sao TB &amp; Phân bố</th>
                <th class="py-3 px-4 text-center">Tỷ lệ Cảm xúc &amp; Khiếu nại</th>
                <th class="py-3 px-4">Tổng hợp Bình luận (Điểm Khen / Phàn nàn)</th>
                <th class="py-3 px-4">Đánh giá Kiểm soát &amp; Đề xuất Admin</th>
                <th class="py-3 px-4 text-center">Lọc bình luận</th>
              </tr>
            </thead>
            <tbody id="summaryTableBody" class="divide-y divide-surface-variant">
              <c:forEach var="ps" items="${productSummaries}">
                <tr class="summary-row hover:bg-surface-container-low/40 transition-colors ${selectedProductId == ps.productId ? 'bg-primary/5' : ''}"
                    data-product-id="${ps.productId}"
                    data-quality="${ps.qualityStatus}"
                    data-rating="${ps.avgRating}"
                    data-reviews="${ps.totalReviews}"
                    data-neg="${ps.negativeCount}"
                    data-search="<c:out value='${ps.productName} ${ps.categoryName} ${ps.praisedKeywords} ${ps.complainedKeywords}'/>">
                  <!-- Sản phẩm -->
                  <td class="py-3.5 px-4 align-top">
                    <div class="flex items-center gap-2.5">
                      <c:if test="${not empty ps.productImage}">
                        <img src="${ps.productImage}" class="w-11 h-11 rounded-xl object-cover border border-outline-variant flex-shrink-0">
                      </c:if>
                      <div>
                        <a href="${pageContext.request.contextPath}/product-detail?id=${ps.productId}" target="_blank" class="font-bold text-on-surface hover:text-primary hover:underline block">
                          <c:out value="${ps.productName}"/>
                        </a>
                        <span class="text-[10px] text-on-surface-variant"><c:out value="${ps.categoryName}"/> • Mã #${ps.productId}</span>
                      </div>
                    </div>
                  </td>

                  <!-- Điểm Sao TB & Phân bố -->
                  <td class="py-3.5 px-4 align-top text-center whitespace-nowrap">
                    <div class="inline-flex items-center gap-1 px-2.5 py-1 rounded-xl ${ps.avgRating >= 4.5 ? 'bg-emerald-50 text-emerald-700 border border-emerald-200' : (ps.avgRating >= 3.6 ? 'bg-amber-50 text-amber-700 border border-amber-200' : 'bg-rose-50 text-rose-700 border border-rose-200')} font-black text-sm">
                      <span>${ps.avgRating}</span>
                      <span class="material-symbols-outlined text-amber-500 text-base" style="font-variation-settings: 'FILL' 1;">star</span>
                    </div>
                    <div class="text-[11px] font-bold text-on-surface mt-1">${ps.totalReviews} lượt đánh giá</div>
                    <div class="text-[10px] text-on-surface-variant mt-0.5">
                      5⭐:${ps.star5Count} | 4⭐:${ps.star4Count} | 3⭐:${ps.star3Count} | 1-2⭐:${ps.star1Count + ps.star2Count}
                    </div>
                  </td>

                  <!-- Tỷ lệ Cảm xúc -->
                  <td class="py-3.5 px-4 align-top text-center whitespace-nowrap">
                    <div class="flex items-center justify-center gap-1.5 text-[11px] font-bold">
                      <span class="px-2 py-0.5 rounded bg-emerald-100 text-emerald-800" title="Tích cực">👍 ${ps.positiveCount} (${ps.positiveRate}%)</span>
                      <span class="px-2 py-0.5 rounded bg-blue-50 text-blue-700" title="Trung tính">😐 ${ps.neutralCount}</span>
                      <span class="px-2 py-0.5 rounded ${ps.negativeCount > 0 ? 'bg-rose-100 text-rose-800' : 'bg-slate-100 text-slate-500'}" title="Tiêu cực">👎 ${ps.negativeCount} (${ps.negativeRate}%)</span>
                    </div>
                    <div class="w-36 h-2 bg-slate-200 rounded-full overflow-hidden flex mx-auto mt-2">
                      <div class="bg-emerald-500 h-full" style="width: ${ps.positiveRate}%"></div>
                      <div class="bg-blue-400 h-full" style="width: ${ps.neutralRate}%"></div>
                      <div class="bg-rose-500 h-full" style="width: ${ps.negativeRate}%"></div>
                    </div>
                    <c:if test="${ps.claimCount > 0}">
                      <span class="inline-block mt-1.5 px-2 py-0.5 rounded-full bg-rose-50 text-rose-700 border border-rose-200 text-[10px] font-bold">
                        🔄 ${ps.claimCount} yêu cầu đổi/hoàn trả
                      </span>
                    </c:if>
                  </td>

                  <!-- Tổng hợp bình luận -->
                  <td class="py-3.5 px-4 align-top max-w-[270px]">
                    <div class="space-y-1.5">
                      <div class="text-[11px]">
                        <span class="font-bold text-emerald-700">✓ Khách khen:</span>
                        <span class="text-on-surface"><c:out value="${ps.praisedKeywords}"/></span>
                      </div>
                      <div class="text-[11px]">
                        <span class="font-bold ${ps.negativeCount > 0 ? 'text-rose-700' : 'text-on-surface-variant'}">! Phản ánh:</span>
                        <span class="${ps.negativeCount > 0 ? 'text-rose-800 font-medium' : 'text-on-surface-variant'}"><c:out value="${ps.complainedKeywords}"/></span>
                      </div>
                    </div>
                  </td>

                  <!-- Trạng thái kiểm soát & Khuyến nghị Admin -->
                  <td class="py-3.5 px-4 align-top max-w-[280px]">
                    <c:choose>
                      <c:when test="${ps.qualityStatus == 'CRITICAL_CHECK'}">
                        <span class="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-[10px] font-bold bg-rose-100 text-rose-800 border border-rose-300 mb-1">
                          ⚠️ <c:out value="${ps.qualityBadgeLabel}"/>
                        </span>
                      </c:when>
                      <c:when test="${ps.qualityStatus == 'WARNING'}">
                        <span class="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-[10px] font-bold bg-amber-100 text-amber-800 border border-amber-300 mb-1">
                          🔎 <c:out value="${ps.qualityBadgeLabel}"/>
                        </span>
                      </c:when>
                      <c:when test="${ps.qualityStatus == 'EXCELLENT'}">
                        <span class="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-[10px] font-bold bg-emerald-100 text-emerald-800 border border-emerald-300 mb-1">
                          🏆 <c:out value="${ps.qualityBadgeLabel}"/>
                        </span>
                      </c:when>
                      <c:otherwise>
                        <span class="inline-flex items-center gap-1 px-2.5 py-0.5 rounded-full text-[10px] font-bold bg-sky-100 text-sky-800 border border-sky-300 mb-1">
                          ✅ <c:out value="${ps.qualityBadgeLabel}"/>
                        </span>
                      </c:otherwise>
                    </c:choose>
                    <p class="text-[11px] text-on-surface-variant leading-relaxed">
                      <c:out value="${ps.adminActionRecommendation}"/>
                    </p>
                  </td>

                  <!-- Nút lọc xem bình luận (AJAX - không tải lại trang) -->
                  <td class="py-3.5 px-4 align-top text-center whitespace-nowrap">
                    <button type="button"
                            onclick="filterReviewsByProduct(${ps.productId}, true)"
                            class="inline-flex items-center gap-1 px-2.5 py-1.5 rounded-xl text-[11px] font-bold transition-all cursor-pointer ${selectedProductId == ps.productId ? 'bg-primary text-white shadow-xs' : 'bg-surface-container hover:bg-primary/10 text-primary border border-outline-variant'}">
                      <span class="material-symbols-outlined text-xs">filter_list</span>
                      <span>Xem (${ps.totalReviews})</span>
                    </button>
                  </td>
                </tr>
              </c:forEach>
              <tr id="summaryEmptyRow" class="hidden">
                <td colspan="6" class="py-8 text-center text-on-surface-variant text-xs">
                  Không có sản phẩm nào khớp với bộ lọc bảng phân tích.
                </td>
              </tr>
            </tbody>
          </table>
        </div>
      </div>
    </div>

    <!-- KHU VỰC BỘ LỌC THÔNG MINH & DANH SÁCH ĐÁNH GIÁ (CẬP NHẬT AJAX TẠI CHỖ - KHÔNG BẬT LÊN ĐẦU TRANG) -->
    <div id="reviewWorkspaceAnchor"></div>
    <div id="reviewWorkspaceContainer" class="space-y-4 transition-opacity duration-150">

      <!-- THANH BỘ LỌC THÔNG MINH -->
      <div class="bg-surface-container-lowest p-4 md:p-5 rounded-2xl border border-outline-variant shadow-sm space-y-3.5">

        <!-- Hàng 1: Preset Cảm xúc & Cần xử lý nhanh -->
        <div class="flex flex-wrap items-center justify-between gap-3">
          <div class="flex items-center gap-2 flex-wrap">
            <button type="button" onclick="applyReviewFilter({sentiment: 'ALL', replyStatus: 'ALL', page: 1})"
                    class="px-3.5 py-2 rounded-xl text-xs font-bold transition-all cursor-pointer ${selectedSentiment eq 'ALL' && selectedReplyStatus eq 'ALL' ? 'bg-primary text-white shadow-sm' : 'bg-surface-container hover:bg-surface-container-high text-on-surface-variant'}">
              Tất cả (${countAll})
            </button>
            <button type="button" onclick="applyReviewFilter({sentiment: 'NEGATIVE', page: 1})"
                    class="px-3.5 py-2 rounded-xl text-xs font-bold transition-all flex items-center gap-1.5 cursor-pointer ${selectedSentiment eq 'NEGATIVE' ? 'bg-amber-600 text-white shadow-sm' : 'bg-amber-50 hover:bg-amber-100 text-amber-800 border border-amber-200'}">
              <span class="w-2 h-2 rounded-full ${selectedSentiment eq 'NEGATIVE' ? 'bg-white' : 'bg-amber-500'}"></span>
              Tiêu cực &amp; Cần CSKH (${countNegative})
            </button>
            <button type="button" onclick="applyReviewFilter({replyStatus: 'UNREPLIED', sentiment: 'ALL', page: 1})"
                    class="px-3.5 py-2 rounded-xl text-xs font-bold transition-all flex items-center gap-1.5 cursor-pointer ${selectedReplyStatus eq 'UNREPLIED' ? 'bg-rose-600 text-white shadow-sm' : 'bg-rose-50 hover:bg-rose-100 text-rose-800 border border-rose-200'}">
              <span class="material-symbols-outlined text-sm">mark_chat_unread</span>
              Chưa phản hồi (${countUnreplied})
            </button>
            <button type="button" onclick="applyReviewFilter({sentiment: 'POSITIVE', page: 1})"
                    class="px-3.5 py-2 rounded-xl text-xs font-bold transition-all flex items-center gap-1.5 cursor-pointer ${selectedSentiment eq 'POSITIVE' ? 'bg-emerald-600 text-white shadow-sm' : 'bg-emerald-50 hover:bg-emerald-100 text-emerald-800 border border-emerald-200'}">
              <span class="w-2 h-2 rounded-full ${selectedSentiment eq 'POSITIVE' ? 'bg-white' : 'bg-emerald-500'}"></span>
              Tích cực (${countPositive})
            </button>
            <button type="button" onclick="applyReviewFilter({sentiment: 'NEUTRAL', page: 1})"
                    class="px-3.5 py-2 rounded-xl text-xs font-bold transition-all cursor-pointer ${selectedSentiment eq 'NEUTRAL' ? 'bg-slate-700 text-white shadow-sm' : 'bg-surface-container hover:bg-surface-container-high text-on-surface-variant'}">
              Trung tính (${countNeutral})
            </button>
          </div>

          <div class="flex items-center gap-2 text-xs">
            <span class="px-3 py-1.5 rounded-xl bg-slate-100 text-slate-700 font-bold">
              Kết quả: <strong class="text-primary">${totalReviews}</strong> đánh giá
            </span>
            <c:if test="${selectedSentiment ne 'ALL' || not empty keyword || not empty selectedProductId || selectedRating ne 'ALL' || selectedReplyStatus ne 'ALL' || selectedSort ne 'newest'}">
              <button type="button" onclick="resetAllReviewFilters()"
                      class="px-3 py-1.5 rounded-xl bg-rose-50 hover:bg-rose-100 text-rose-700 border border-rose-200 font-bold flex items-center gap-1 cursor-pointer transition-colors">
                <span class="material-symbols-outlined text-sm">restart_alt</span>
                <span>Đặt lại lọc</span>
              </button>
            </c:if>
          </div>
        </div>

        <!-- Hàng 2: Bộ lọc chi tiết thông minh (Live Search, Sản phẩm, Số sao, Trạng thái phản hồi, Sắp xếp) -->
        <form id="reviewSmartFilterForm" onsubmit="event.preventDefault(); applyReviewFilter({keyword: document.getElementById('filterKeywordInput').value, page: 1});"
              class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-12 gap-2.5 items-center pt-2 border-t border-surface-variant/70">

          <!-- Tìm kiếm live debounce -->
          <div class="lg:col-span-4 relative">
            <span class="material-symbols-outlined absolute left-3 top-1/2 -translate-y-1/2 text-on-surface-variant text-sm">search</span>
            <input type="text" id="filterKeywordInput" name="keyword" value="<c:out value='${keyword}'/>"
                   oninput="debouncedKeywordFilter(this.value)"
                   placeholder="Tìm tên sản phẩm, tên khách, bình luận, mã đơn..."
                   class="w-full pl-9 pr-8 py-2 text-xs rounded-xl bg-surface-container border border-outline-variant focus:border-primary focus:bg-white focus:ring-1 focus:ring-primary outline-none transition-colors">
            <c:if test="${not empty keyword}">
              <button type="button" onclick="document.getElementById('filterKeywordInput').value=''; applyReviewFilter({keyword: '', page: 1});"
                      class="absolute right-2.5 top-1/2 -translate-y-1/2 text-slate-400 hover:text-slate-600 cursor-pointer" title="Xóa từ khóa">
                <span class="material-symbols-outlined text-sm">close</span>
              </button>
            </c:if>
          </div>

          <!-- Lọc theo Sản phẩm -->
          <div class="lg:col-span-3">
            <select id="filterProductSelect" onchange="applyReviewFilter({productId: this.value, page: 1})"
                    class="w-full px-3 py-2 text-xs font-semibold rounded-xl bg-surface-container border border-outline-variant focus:border-primary focus:bg-white outline-none cursor-pointer">
              <option value="">-- Tất cả sản phẩm --</option>
              <c:forEach var="ps" items="${productSummaries}">
                <option value="${ps.productId}" ${selectedProductId == ps.productId ? 'selected' : ''}>
                  <c:out value="${ps.productName}"/> (${ps.totalReviews} | ${ps.avgRating}⭐)
                </option>
              </c:forEach>
            </select>
          </div>

          <!-- Lọc theo Số sao -->
          <div class="lg:col-span-2">
            <select id="filterRatingSelect" onchange="applyReviewFilter({rating: this.value, page: 1})"
                    class="w-full px-3 py-2 text-xs font-semibold rounded-xl bg-surface-container border border-outline-variant focus:border-primary focus:bg-white outline-none cursor-pointer">
              <option value="ALL" ${selectedRating eq 'ALL' ? 'selected' : ''}>⭐ Tất cả số sao</option>
              <option value="LOW" ${selectedRating eq 'LOW' ? 'selected' : ''}>⚠️ 1–2 sao (Thấp)</option>
              <option value="5" ${selectedRating eq '5' ? 'selected' : ''}>5 sao</option>
              <option value="4" ${selectedRating eq '4' ? 'selected' : ''}>4 sao</option>
              <option value="3" ${selectedRating eq '3' ? 'selected' : ''}>3 sao</option>
              <option value="2" ${selectedRating eq '2' ? 'selected' : ''}>2 sao</option>
              <option value="1" ${selectedRating eq '1' ? 'selected' : ''}>1 sao</option>
            </select>
          </div>

          <!-- Lọc theo Trạng thái phản hồi -->
          <div class="lg:col-span-2">
            <select id="filterReplyStatusSelect" onchange="applyReviewFilter({replyStatus: this.value, page: 1})"
                    class="w-full px-3 py-2 text-xs font-semibold rounded-xl bg-surface-container border border-outline-variant focus:border-primary focus:bg-white outline-none cursor-pointer">
              <option value="ALL" ${selectedReplyStatus eq 'ALL' ? 'selected' : ''}>💬 Tất cả phản hồi</option>
              <option value="UNREPLIED" ${selectedReplyStatus eq 'UNREPLIED' ? 'selected' : ''}>⏳ Chưa phản hồi</option>
              <option value="REPLIED" ${selectedReplyStatus eq 'REPLIED' ? 'selected' : ''}>✅ Đã phản hồi</option>
              <option value="AI_REPLIED" ${selectedReplyStatus eq 'AI_REPLIED' ? 'selected' : ''}>🤖 AI đã trả lời</option>
              <option value="ADMIN_REPLIED" ${selectedReplyStatus eq 'ADMIN_REPLIED' ? 'selected' : ''}>👤 Admin đã trả lời</option>
            </select>
          </div>

          <!-- Sắp xếp thông minh -->
          <div class="lg:col-span-1">
            <select id="filterSortSelect" onchange="applyReviewFilter({sort: this.value, page: 1})" title="Sắp xếp danh sách"
                    class="w-full px-2.5 py-2 text-xs font-semibold rounded-xl bg-surface-container border border-outline-variant focus:border-primary focus:bg-white outline-none cursor-pointer">
              <option value="newest" ${selectedSort eq 'newest' ? 'selected' : ''}>Mới nhất</option>
              <option value="unreplied_first" ${selectedSort eq 'unreplied_first' ? 'selected' : ''}>Chưa trả lời</option>
              <option value="rating_asc" ${selectedSort eq 'rating_asc' ? 'selected' : ''}>Sao ↑</option>
              <option value="rating_desc" ${selectedSort eq 'rating_desc' ? 'selected' : ''}>Sao ↓</option>
            </select>
          </div>
        </form>

        <!-- Chips hiển thị bộ lọc đang bật -->
        <c:if test="${not empty selectedProductId || selectedRating ne 'ALL' || selectedReplyStatus ne 'ALL' || not empty keyword}">
          <div class="flex flex-wrap items-center gap-2 pt-1 text-[11px]">
            <span class="text-on-surface-variant font-semibold">Đang lọc:</span>
            <c:if test="${not empty selectedProductId}">
              <span class="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-primary/10 text-primary font-bold border border-primary/20">
                Sản phẩm: <c:out value="${selectedProductName != null ? selectedProductName : '#'.concat(selectedProductId)}"/>
                <button type="button" onclick="applyReviewFilter({productId: '', page: 1})" class="hover:text-rose-600 cursor-pointer font-black ml-0.5">×</button>
              </span>
            </c:if>
            <c:if test="${selectedRating ne 'ALL'}">
              <span class="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-amber-50 text-amber-800 font-bold border border-amber-200">
                Số sao: ${selectedRating eq 'LOW' ? '1–2 sao' : selectedRating.concat(' sao')}
                <button type="button" onclick="applyReviewFilter({rating: 'ALL', page: 1})" class="hover:text-rose-600 cursor-pointer font-black ml-0.5">×</button>
              </span>
            </c:if>
            <c:if test="${selectedReplyStatus ne 'ALL'}">
              <span class="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-blue-50 text-blue-800 font-bold border border-blue-200">
                Phản hồi: ${selectedReplyStatus}
                <button type="button" onclick="applyReviewFilter({replyStatus: 'ALL', page: 1})" class="hover:text-rose-600 cursor-pointer font-black ml-0.5">×</button>
              </span>
            </c:if>
            <c:if test="${not empty keyword}">
              <span class="inline-flex items-center gap-1 px-2.5 py-1 rounded-full bg-slate-100 text-slate-800 font-bold border border-slate-200">
                Từ khóa: "<c:out value="${keyword}"/>"
                <button type="button" onclick="document.getElementById('filterKeywordInput').value=''; applyReviewFilter({keyword: '', page: 1})" class="hover:text-rose-600 cursor-pointer font-black ml-0.5">×</button>
              </span>
            </c:if>
          </div>
        </c:if>
      </div>

      <!-- BẢNG DANH SÁCH ĐÁNH GIÁ -->
      <div class="bg-surface-container-lowest rounded-2xl border border-outline-variant shadow-sm overflow-hidden">
        <div class="overflow-x-auto">
          <table class="w-full text-left text-xs border-collapse">
            <thead class="bg-surface-container-low text-on-surface-variant uppercase font-label-bold tracking-wider border-b border-surface-variant">
              <tr>
                <th class="py-3.5 px-4 w-44">Khách hàng</th>
                <th class="py-3.5 px-4 w-48">Sản phẩm</th>
                <th class="py-3.5 px-4 w-56">Đánh giá &amp; Ảnh</th>
                <th class="py-3.5 px-4 w-32 text-center">Cảm xúc AI</th>
                <th class="py-3.5 px-4">Phản hồi của Shop</th>
                <th class="py-3.5 px-4 w-36 text-center">Thao tác</th>
              </tr>
            </thead>
            <tbody class="divide-y divide-surface-variant">
              <c:choose>
                <c:when test="${not empty reviews}">
                  <c:forEach var="rv" items="${reviews}">
                    <tr class="hover:bg-surface-container-lowest/50 transition-colors ${rv.sentiment eq 'NEGATIVE' ? 'bg-amber-50/20' : ''}">
                      <!-- Khách hàng -->
                      <td class="py-3.5 px-4 align-top">
                        <div class="flex items-center gap-2.5">
                          <c:choose>
                            <c:when test="${not empty rv.avatarUrl}">
                              <img src="${rv.avatarUrl}" class="w-8 h-8 rounded-full object-cover border border-outline-variant">
                            </c:when>
                            <c:otherwise>
                              <div class="w-8 h-8 rounded-full bg-primary/10 text-primary font-bold flex items-center justify-center text-xs">
                                ${not empty rv.userName ? rv.userName.substring(0,1).toUpperCase() : 'U'}
                              </div>
                            </c:otherwise>
                          </c:choose>
                          <div>
                            <div class="font-bold text-on-surface"><c:out value="${rv.userName}"/></div>
                            <div class="text-[10px] text-on-surface-variant"><fmt:formatDate value="${rv.createdAt}" pattern="dd/MM/yyyy HH:mm"/></div>
                          </div>
                        </div>
                      </td>

                      <!-- Sản phẩm -->
                      <td class="py-3.5 px-4 align-top">
                        <div class="flex items-center gap-2">
                          <c:if test="${not empty rv.productImage}">
                            <img src="${rv.productImage}" class="w-10 h-10 rounded-lg object-cover border border-outline-variant flex-shrink-0">
                          </c:if>
                          <div>
                            <a href="${pageContext.request.contextPath}/product-detail?id=${rv.productId}" target="_blank" class="font-bold text-primary hover:underline line-clamp-2">
                              <c:out value="${rv.productName}"/>
                            </a>
                            <span class="text-[10px] text-on-surface-variant">Đơn #${rv.orderId}</span>
                          </div>
                        </div>
                      </td>

                      <!-- Đánh giá -->
                      <td class="py-3.5 px-4 align-top">
                        <div class="flex items-center gap-1 mb-1">
                          <c:forEach begin="1" end="5" var="i">
                            <span class="material-symbols-outlined text-[14px] ${i <= rv.rating ? 'text-amber-500' : 'text-gray-300'}" style="font-variation-settings: 'FILL' 1;">star</span>
                          </c:forEach>
                          <span class="text-[11px] font-bold ml-1 ${rv.rating le 2 ? 'text-amber-700' : 'text-emerald-700'}">${rv.rating} sao</span>
                        </div>
                        <p class="text-on-surface font-normal leading-relaxed">
                          <c:out value="${rv.comment}"/>
                        </p>
                        <c:if test="${not empty rv.imageUrl}">
                          <div class="mt-1.5">
                            <img src="${rv.imageUrl}" onclick="showPhoto('${rv.imageUrl}')" 
                                 class="w-12 h-12 object-cover rounded-lg border border-outline-variant cursor-pointer hover:opacity-80 transition-opacity shadow-sm">
                          </div>
                        </c:if>
                      </td>

                      <!-- Cảm xúc AI -->
                      <td class="py-3.5 px-4 align-top text-center">
                        <c:choose>
                          <c:when test="${rv.sentiment eq 'NEGATIVE'}">
                            <span class="inline-flex items-center gap-1 px-2.5 py-1 rounded-full text-[11px] font-bold bg-amber-100 text-amber-800 border border-amber-300">
                              <span class="material-symbols-outlined text-xs">warning</span>
                              Tiêu cực
                            </span>
                          </c:when>
                          <c:when test="${rv.sentiment eq 'POSITIVE'}">
                            <span class="inline-flex items-center gap-1 px-2.5 py-1 rounded-full text-[11px] font-bold bg-emerald-100 text-emerald-800 border border-emerald-300">
                              <span class="material-symbols-outlined text-xs">check_circle</span>
                              Tích cực
                            </span>
                          </c:when>
                          <c:otherwise>
                            <span class="inline-flex items-center gap-1 px-2.5 py-1 rounded-full text-[11px] font-bold bg-blue-50 text-blue-800 border border-blue-200">
                              <span class="material-symbols-outlined text-xs">info</span>
                              Trung tính
                            </span>
                          </c:otherwise>
                        </c:choose>
                      </td>

                      <!-- Phản hồi của Shop -->
                      <td class="py-3.5 px-4 align-top">
                        <c:choose>
                          <c:when test="${not empty rv.reply}">
                            <div class="p-2.5 rounded-xl ${rv.sentiment eq 'NEGATIVE' ? 'bg-amber-50/80 border border-amber-200' : 'bg-surface-container-low border border-surface-variant'}">
                              <div class="flex items-center justify-between mb-1">
                                <span class="font-bold text-[10px] uppercase tracking-wider ${rv.replyBy eq 'AI_AGENT' ? 'text-primary' : 'text-slate-700'}">
                                  ${rv.replyBy eq 'AI_AGENT' ? '🤖 Trợ lý AI CSKH' : '👤 Quản trị viên'}
                                </span>
                                <c:if test="${not empty rv.replyAt}">
                                  <span class="text-[10px] text-on-surface-variant">
                                    <fmt:formatDate value="${rv.replyAt}" pattern="dd/MM HH:mm"/>
                                  </span>
                                </c:if>
                              </div>
                              <p class="text-xs text-on-surface leading-relaxed">
                                <c:out value="${rv.reply}"/>
                              </p>
                            </div>
                          </c:when>
                          <c:otherwise>
                            <span class="inline-flex items-center gap-1 px-2.5 py-1 rounded-lg bg-rose-50 text-rose-700 border border-rose-200 text-[11px] font-bold">
                              <span class="material-symbols-outlined text-xs">schedule</span>
                              Chưa có phản hồi
                            </span>
                          </c:otherwise>
                        </c:choose>
                      </td>

                      <!-- Thao tác -->
                      <td class="py-3.5 px-4 align-top text-center">
                        <div class="flex flex-col gap-1.5 items-center">
                          <button type="button"
                                  data-id="${rv.id}"
                                  data-user="<c:out value='${rv.userName}'/>"
                                  data-reply="<c:out value='${rv.reply != null ? rv.reply : ""}'/>"
                                  onclick="openReplyModalFromBtn(this)"
                                  class="w-full px-2.5 py-1 bg-surface-container hover:bg-surface-container-high text-on-surface rounded-lg font-bold text-[11px] flex items-center justify-center gap-1 transition-all cursor-pointer">
                            <span class="material-symbols-outlined text-xs">edit_note</span>
                            ${not empty rv.reply ? 'Sửa phản hồi' : 'Phản hồi ngay'}
                          </button>

                          <c:if test="${rv.userId != null}">
                            <a href="${pageContext.request.contextPath}/admin/chat?userId=${rv.userId}" 
                               class="w-full px-2.5 py-1 bg-primary/10 hover:bg-primary text-primary hover:text-white rounded-lg font-bold text-[11px] flex items-center justify-center gap-1 transition-all">
                              <span class="material-symbols-outlined text-xs">chat</span>
                              Chat với khách
                            </a>
                          </c:if>

                          <button type="button" onclick="regenerateAIReply(${rv.id})"
                                  class="w-full px-2 py-0.5 text-on-surface-variant hover:text-primary text-[10px] flex items-center justify-center gap-1 cursor-pointer">
                            <span class="material-symbols-outlined text-[10px]">auto_awesome</span>
                            AI soạn lại
                          </button>
                        </div>
                      </td>
                    </tr>
                  </c:forEach>
                </c:when>
                <c:otherwise>
                  <tr>
                    <td colspan="6" class="py-12 text-center text-on-surface-variant">
                      <span class="material-symbols-outlined text-4xl mb-2 text-slate-300">inbox</span>
                      <p class="font-medium">Không tìm thấy đánh giá nào phù hợp với bộ lọc.</p>
                      <button type="button" onclick="resetAllReviewFilters()"
                              class="mt-3 px-4 py-1.5 rounded-xl bg-primary/10 hover:bg-primary hover:text-white text-primary text-xs font-bold transition-colors cursor-pointer">
                        Đặt lại tất cả bộ lọc
                      </button>
                    </td>
                  </tr>
                </c:otherwise>
              </c:choose>
            </tbody>
          </table>
        </div>

        <!-- PHÂN TRANG (AJAX - KHÔNG BẬT LÊN ĐẦU TRANG) -->
        <c:if test="${totalPages > 1}">
          <div class="px-6 py-4 bg-surface-container-low border-t border-surface-variant flex items-center justify-between">
            <span class="text-xs text-on-surface-variant">Trang <strong>${currentPage}</strong> / ${totalPages} (${totalReviews} đánh giá)</span>
            <div class="flex items-center gap-1 flex-wrap">
              <c:forEach begin="1" end="${totalPages}" var="p">
                <button type="button" onclick="applyReviewFilter({page: ${p}})"
                        class="w-8 h-8 rounded-lg text-xs font-bold flex items-center justify-center transition-all cursor-pointer ${currentPage == p ? 'bg-primary text-white shadow-sm' : 'bg-surface-container hover:bg-surface-container-high text-on-surface'}">
                  ${p}
                </button>
              </c:forEach>
            </div>
          </div>
        </c:if>
      </div>

    </div><!-- /reviewWorkspaceContainer -->
  </div>
</main>

<!-- TOAST THÔNG BÁO -->
<div id="reviewToast" class="fixed bottom-5 right-5 z-50 hidden px-4 py-3 rounded-2xl shadow-xl text-xs font-bold flex items-center gap-2 border"></div>

<!-- MODAL CHỈNH SỬA PHẢN HỒI -->
<div id="replyModal" class="fixed inset-0 z-50 bg-black/60 backdrop-blur-sm hidden flex items-center justify-center p-4" onclick="closeReplyModal()">
  <div class="bg-surface-container-lowest w-full max-w-lg rounded-2xl shadow-2xl border border-outline-variant overflow-hidden" onclick="event.stopPropagation()">
    <div class="px-6 py-4 border-b border-surface-variant flex items-center justify-between">
      <h3 class="font-bold text-sm text-on-surface flex items-center gap-2">
        <span class="material-symbols-outlined text-primary">rate_review</span>
        Chỉnh sửa phản hồi của Cửa Hàng
      </h3>
      <button type="button" onclick="closeReplyModal()" class="p-1 rounded-full hover:bg-surface-container text-on-surface-variant cursor-pointer">
        <span class="material-symbols-outlined text-sm">close</span>
      </button>
    </div>

    <form id="replyModalForm" onsubmit="submitAdminReply(event)" class="p-6 space-y-4">
      <input type="hidden" id="modalReviewId" name="reviewId" value="">

      <div>
        <label class="block text-xs font-bold text-on-surface-variant mb-1">Khách hàng nhận phản hồi:</label>
        <div id="modalCustomerName" class="text-xs font-bold text-on-surface bg-surface-container p-2.5 rounded-xl border border-outline-variant"></div>
      </div>

      <div>
        <label class="block text-xs font-bold text-on-surface-variant mb-1">Nội dung phản hồi chính thức:</label>
        <textarea id="modalReplyContent" name="replyContent" rows="5" required
                  placeholder="Nhập nội dung phản hồi chân thành tới khách hàng..."
                  class="w-full text-xs p-3 rounded-xl bg-surface-container border border-outline-variant focus:border-primary focus:ring-1 focus:ring-primary outline-none leading-relaxed"></textarea>
      </div>

      <div class="flex items-center justify-end gap-2 pt-2">
        <button type="button" onclick="closeReplyModal()" 
                class="px-4 py-2 rounded-xl text-xs font-bold bg-surface-container hover:bg-surface-container-high text-on-surface cursor-pointer">
          Hủy bỏ
        </button>
        <button type="submit" id="saveReplyBtn"
                class="px-5 py-2 rounded-xl text-xs font-bold bg-primary text-white hover:bg-primary-container hover:text-on-primary-container shadow-sm cursor-pointer">
          Lưu phản hồi
        </button>
      </div>
    </form>
  </div>
</div>

<!-- MODAL LIGHTBOX XEM ẢNH -->
<div id="photoModal" class="fixed inset-0 z-50 bg-black/80 backdrop-blur-sm hidden flex items-center justify-center p-4 cursor-pointer" onclick="this.classList.add('hidden')">
  <div class="relative max-w-xl max-h-[85vh]">
    <img id="photoModalImg" src="" class="max-w-full max-h-[85vh] rounded-xl shadow-2xl object-contain">
  </div>
</div>

<script>
  const REVIEWS_ENDPOINT = '${pageContext.request.contextPath}/admin/reviews';

  const currentFilterState = {
    sentiment: '${selectedSentiment}',
    keyword: '<c:out value="${keyword}"/>',
    productId: '${selectedProductId != null ? selectedProductId : ""}',
    rating: '${selectedRating}',
    replyStatus: '${selectedReplyStatus}',
    sort: '${selectedSort}',
    page: ${currentPage}
  };

  let keywordDebounceTimer = null;
  let activeFetchController = null;

  function buildReviewQueryUrl(state) {
    const params = new URLSearchParams();
    params.set('sentiment', state.sentiment || 'ALL');
    if (state.keyword && state.keyword.trim() !== '') params.set('keyword', state.keyword.trim());
    if (state.productId && String(state.productId).trim() !== '') params.set('productId', String(state.productId).trim());
    if (state.rating && state.rating !== 'ALL') params.set('rating', state.rating);
    if (state.replyStatus && state.replyStatus !== 'ALL') params.set('replyStatus', state.replyStatus);
    if (state.sort && state.sort !== 'newest') params.set('sort', state.sort);
    if (state.page && state.page > 1) params.set('page', String(state.page));
    return REVIEWS_ENDPOINT + '?' + params.toString();
  }

  function applyReviewFilter(overrides, scrollToReviews) {
    Object.assign(currentFilterState, overrides || {});
    const url = buildReviewQueryUrl(currentFilterState);
    const scrollEl = document.getElementById('reviewsScrollContainer');
    const savedScrollTop = scrollEl ? scrollEl.scrollTop : 0;
    const wasKeywordFocused = document.activeElement && document.activeElement.id === 'filterKeywordInput';
    const savedCursorPos = wasKeywordFocused ? document.activeElement.selectionStart : null;
    const container = document.getElementById('reviewWorkspaceContainer');

    if (activeFetchController) {
      activeFetchController.abort();
    }
    activeFetchController = new AbortController();

    if (container) container.style.opacity = '0.55';

    fetch(url, {
      credentials: 'same-origin',
      cache: 'no-store',
      signal: activeFetchController.signal
    })
    .then(res => res.text())
    .then(html => {
      const parser = new DOMParser();
      const doc = parser.parseFromString(html, 'text/html');

      const newWorkspace = doc.getElementById('reviewWorkspaceContainer');
      const newKpi = doc.getElementById('kpiStatsContainer');
      if (newWorkspace && container) {
        container.innerHTML = newWorkspace.innerHTML;
      }
      if (newKpi) {
        const curKpi = document.getElementById('kpiStatsContainer');
        if (curKpi) curKpi.innerHTML = newKpi.innerHTML;
      }

      // Khôi phục focus ô tìm kiếm nếu đang gõ
      if (wasKeywordFocused) {
        const newInput = document.getElementById('filterKeywordInput');
        if (newInput) {
          newInput.focus({ preventScroll: true });
          if (savedCursorPos !== null) {
            try { newInput.setSelectionRange(savedCursorPos, savedCursorPos); } catch (e) {}
          }
        }
      }

      // Highlight dòng sản phẩm đang được chọn trong bảng phân tích phía trên
      document.querySelectorAll('.summary-row').forEach(row => {
        const pid = row.getAttribute('data-product-id');
        if (currentFilterState.productId && String(pid) === String(currentFilterState.productId)) {
          row.classList.add('bg-primary/5');
        } else {
          row.classList.remove('bg-primary/5');
        }
      });

      window.history.replaceState({}, '', url);
      if (container) container.style.opacity = '1';

      if (scrollToReviews) {
        const anchor = document.getElementById('reviewWorkspaceAnchor');
        if (anchor) anchor.scrollIntoView({ behavior: 'smooth', block: 'start' });
      } else if (scrollEl) {
        // Giữ nguyên vị trí cuộn chính xác, tuyệt đối không bật lên đầu trang
        scrollEl.scrollTop = savedScrollTop;
      }
    })
    .catch(err => {
      if (err.name !== 'AbortError' && container) {
        container.style.opacity = '1';
      }
    });
  }

  function debouncedKeywordFilter(val) {
    clearTimeout(keywordDebounceTimer);
    keywordDebounceTimer = setTimeout(() => {
      applyReviewFilter({ keyword: val, page: 1 }, false);
    }, 350);
  }

  function filterReviewsByProduct(productId, shouldScrollToList) {
    applyReviewFilter({ productId: String(productId), page: 1 }, !!shouldScrollToList);
  }

  function resetAllReviewFilters() {
    applyReviewFilter({
      sentiment: 'ALL',
      keyword: '',
      productId: '',
      rating: 'ALL',
      replyStatus: 'ALL',
      sort: 'newest',
      page: 1
    }, false);
  }

  // =========================================================================
  // LỌC & SẮP XẾP TỨC THÌ BẢNG PHÂN TÍCH SẢN PHẨM (CLIENT-SIDE, ZERO RELOAD)
  // =========================================================================
  let summaryQualityFilter = 'ALL';

  function setSummaryQualityFilter(mode) {
    summaryQualityFilter = mode;
    document.querySelectorAll('.summary-q-btn').forEach(btn => {
      const m = btn.getAttribute('data-quality-filter');
      if (m === mode) {
        btn.classList.add('ring-2', 'ring-primary', 'ring-offset-1');
      } else {
        btn.classList.remove('ring-2', 'ring-primary', 'ring-offset-1');
      }
    });
    filterSummaryRows();
  }

  function filterSummaryRows() {
    const q = (document.getElementById('summarySearchInput')?.value || '').trim().toLowerCase();
    const rows = document.querySelectorAll('#summaryTableBody .summary-row');
    let visibleCount = 0;

    rows.forEach(row => {
      const quality = row.getAttribute('data-quality');
      const text = (row.getAttribute('data-search') || '').toLowerCase();

      let matchQuality = true;
      if (summaryQualityFilter === 'ATTENTION') {
        matchQuality = (quality === 'CRITICAL_CHECK' || quality === 'WARNING');
      } else if (summaryQualityFilter !== 'ALL') {
        matchQuality = (quality === summaryQualityFilter);
      }

      const matchText = !q || text.includes(q);
      if (matchQuality && matchText) {
        row.classList.remove('hidden');
        visibleCount++;
      } else {
        row.classList.add('hidden');
      }
    });

    const emptyRow = document.getElementById('summaryEmptyRow');
    if (emptyRow) {
      emptyRow.classList.toggle('hidden', visibleCount > 0);
    }
  }

  function sortSummaryRows() {
    const mode = document.getElementById('summarySortSelect')?.value || 'neg_desc';
    const tbody = document.getElementById('summaryTableBody');
    if (!tbody) return;
    const rows = Array.from(tbody.querySelectorAll('.summary-row'));

    rows.sort((a, b) => {
      const negA = parseInt(a.getAttribute('data-neg') || '0', 10);
      const negB = parseInt(b.getAttribute('data-neg') || '0', 10);
      const ratA = parseFloat(a.getAttribute('data-rating') || '0');
      const ratB = parseFloat(b.getAttribute('data-rating') || '0');
      const revA = parseInt(a.getAttribute('data-reviews') || '0', 10);
      const revB = parseInt(b.getAttribute('data-reviews') || '0', 10);

      if (mode === 'rating_asc') return ratA - ratB || revB - revA;
      if (mode === 'rating_desc') return ratB - ratA || revB - revA;
      if (mode === 'reviews_desc') return revB - revA || ratA - ratB;
      return negB - negA || revB - revA || ratA - ratB;
    });

    const emptyRow = document.getElementById('summaryEmptyRow');
    rows.forEach(r => tbody.insertBefore(r, emptyRow || null));
  }

  function toggleSummaryPanel() {
    const body = document.getElementById('productSummaryPanelBody');
    const icon = document.getElementById('toggleSummaryIcon');
    const label = document.getElementById('toggleSummaryLabel');
    if (!body) return;
    const isHidden = body.classList.toggle('hidden');
    icon.innerText = isHidden ? 'expand_more' : 'expand_less';
    label.innerText = isHidden ? 'Mở rộng' : 'Thu gọn';
    try { localStorage.setItem('fruitables_review_summary_collapsed', isHidden ? '1' : '0'); } catch (e) {}
  }

  // Khôi phục trạng thái thu gọn của bảng phân tích
  document.addEventListener('DOMContentLoaded', function() {
    try {
      if (localStorage.getItem('fruitables_review_summary_collapsed') === '1') {
        toggleSummaryPanel();
      }
    } catch (e) {}
  });

  // =========================================================================
  // MODAL PHẢN HỒI & AI SOẠN LẠI (AJAX - GIỮ NGUYÊN VỊ TRÍ CUỘN)
  // =========================================================================
  function openReplyModalFromBtn(btn) {
    openReplyModal(btn.dataset.id, btn.dataset.user, btn.dataset.reply);
  }

  function openReplyModal(id, customerName, currentReply) {
    document.getElementById('modalReviewId').value = id;
    document.getElementById('modalCustomerName').innerText = customerName;
    document.getElementById('modalReplyContent').value = currentReply || '';
    document.getElementById('replyModal').classList.remove('hidden');
  }

  function closeReplyModal() {
    document.getElementById('replyModal').classList.add('hidden');
  }

  function submitAdminReply(event) {
    event.preventDefault();
    const reviewId = document.getElementById('modalReviewId').value;
    const replyContent = document.getElementById('modalReplyContent').value;
    const btn = document.getElementById('saveReplyBtn');
    if (btn) { btn.disabled = true; btn.innerText = 'Đang lưu...'; }

    const body = new URLSearchParams();
    body.set('action', 'update_reply');
    body.set('reviewId', reviewId);
    body.set('replyContent', replyContent);

    fetch(REVIEWS_ENDPOINT, {
      method: 'POST',
      credentials: 'same-origin',
      headers: {
        'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8',
        'X-Requested-With': 'XMLHttpRequest'
      },
      body: body.toString()
    })
    .then(res => res.json())
    .then(data => {
      closeReplyModal();
      showToast(data.message || 'Đã cập nhật phản hồi!', !!data.success);
      if (data.success) {
        applyReviewFilter({}, false);
      }
    })
    .catch(() => showToast('Lỗi kết nối khi lưu phản hồi.', false))
    .finally(() => {
      if (btn) { btn.disabled = false; btn.innerText = 'Lưu phản hồi'; }
    });
  }

  function regenerateAIReply(reviewId) {
    if (!confirm('Bạn có muốn AI phân tích và tạo lại phản hồi cho đánh giá này?')) return;
    showToast('AI đang phân tích và soạn lại phản hồi...', true);

    const body = new URLSearchParams();
    body.set('action', 'regenerate_ai');
    body.set('reviewId', String(reviewId));

    fetch(REVIEWS_ENDPOINT, {
      method: 'POST',
      credentials: 'same-origin',
      headers: {
        'Content-Type': 'application/x-www-form-urlencoded; charset=UTF-8',
        'X-Requested-With': 'XMLHttpRequest'
      },
      body: body.toString()
    })
    .then(res => res.json())
    .then(data => {
      showToast(data.message || 'Hoàn tất!', !!data.success);
      if (data.success) {
        applyReviewFilter({}, false);
      }
    })
    .catch(() => showToast('Lỗi khi gọi AI soạn lại phản hồi.', false));
  }

  function showToast(msg, ok) {
    const toast = document.getElementById('reviewToast');
    if (!toast) return;
    toast.className = 'fixed bottom-5 right-5 z-50 px-4 py-3 rounded-2xl shadow-xl text-xs font-bold flex items-center gap-2 border '
      + (ok ? 'bg-emerald-50 text-emerald-800 border-emerald-200' : 'bg-rose-50 text-rose-800 border-rose-200');
    toast.innerHTML = '<span class="material-symbols-outlined text-base">' + (ok ? 'check_circle' : 'error') + '</span><span></span>';
    toast.querySelector('span:last-child').innerText = msg;
    toast.classList.remove('hidden');
    clearTimeout(window.__reviewToastTimer);
    window.__reviewToastTimer = setTimeout(() => toast.classList.add('hidden'), 3500);
  }

  function showPhoto(url) {
    document.getElementById('photoModalImg').src = url;
    document.getElementById('photoModal').classList.remove('hidden');
  }
</script>

</body>
</html>
