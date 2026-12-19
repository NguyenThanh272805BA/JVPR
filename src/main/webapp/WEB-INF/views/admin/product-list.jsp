<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib prefix="c" uri="http://java.sun.com/jsp/jstl/core" %>
<%@ taglib prefix="fmt" uri="http://java.sun.com/jsp/jstl/fmt" %>
<%@ taglib prefix="fn" uri="http://java.sun.com/jsp/jstl/functions" %>

<%
    // Tự động nạp dữ liệu thống kê và danh mục nếu Servlet chưa nạp (phòng ngừa trường hợp Tomcat chưa reload class Servlet)
    if (request.getAttribute("stats") == null) {
        try {
            vn.edu.eaut.fruitables.service.IProductService prdSvc = new vn.edu.eaut.fruitables.service.impl.ProductServiceImpl();
            request.setAttribute("stats", prdSvc.getProductStats());
        } catch (Throwable t) {
            try (java.sql.Connection conn = vn.edu.eaut.fruitables.util.DBConnectionUtil.getConnection();
                 java.sql.PreparedStatement ps = conn.prepareStatement(
                     "SELECT COUNT(*) as total_count, " +
                     "COALESCE(SUM(CASE WHEN status = 1 THEN 1 ELSE 0 END), 0) as active_count, " +
                     "COALESCE(SUM(CASE WHEN status = 0 THEN 1 ELSE 0 END), 0) as inactive_count, " +
                     "COALESCE(SUM(CASE WHEN stock > 20 THEN 1 ELSE 0 END), 0) as in_stock_count, " +
                     "COALESCE(SUM(CASE WHEN stock > 0 AND stock <= 20 THEN 1 ELSE 0 END), 0) as low_stock_count, " +
                     "COALESCE(SUM(CASE WHEN stock <= 0 THEN 1 ELSE 0 END), 0) as out_of_stock_count, " +
                     "COALESCE(SUM(CASE WHEN storage_type = 'COLD_CHAIN' THEN 1 ELSE 0 END), 0) as cold_chain_count, " +
                     "COALESCE(SUM(CASE WHEN is_free_shipping = 1 THEN 1 ELSE 0 END), 0) as free_shipping_count FROM products");
                 java.sql.ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    java.util.Map<String, Object> fallbackStats = new java.util.HashMap<>();
                    fallbackStats.put("totalCount", rs.getInt("total_count"));
                    fallbackStats.put("activeCount", rs.getInt("active_count"));
                    fallbackStats.put("inactiveCount", rs.getInt("inactive_count"));
                    fallbackStats.put("inStockCount", rs.getInt("in_stock_count"));
                    fallbackStats.put("lowStockCount", rs.getInt("low_stock_count"));
                    fallbackStats.put("outOfStockCount", rs.getInt("out_of_stock_count"));
                    fallbackStats.put("coldChainCount", rs.getInt("cold_chain_count"));
                    fallbackStats.put("freeShippingCount", rs.getInt("free_shipping_count"));
                    request.setAttribute("stats", fallbackStats);
                }
            } catch (Throwable ignored) {}
        }
    }
    if (request.getAttribute("categories") == null) {
        try {
            vn.edu.eaut.fruitables.service.ICategoryService catSvc = new vn.edu.eaut.fruitables.service.impl.CategoryServiceImpl();
            request.setAttribute("categories", catSvc.findAll());
        } catch (Throwable ignored) {}
    }
%>

<c:set var="totalCount" value="${stats != null && stats.totalCount != null ? stats.totalCount : fn:length(products)}"/>
<c:set var="activeCount" value="${stats != null && stats.activeCount != null ? stats.activeCount : 0}"/>
<c:set var="lowStockCount" value="${stats != null && stats.lowStockCount != null ? stats.lowStockCount : 0}"/>
<c:set var="outOfStockCount" value="${stats != null && stats.outOfStockCount != null ? stats.outOfStockCount : 0}"/>
<c:set var="coldChainCount" value="${stats != null && stats.coldChainCount != null ? stats.coldChainCount : 0}"/>
<c:set var="inactiveCount" value="${stats != null && stats.inactiveCount != null ? stats.inactiveCount : 0}"/>
<c:set var="freeShippingCount" value="${stats != null && stats.freeShippingCount != null ? stats.freeShippingCount : 0}"/>

<%-- Nếu stats bị thiếu hoặc rỗng, tự động tính từ danh sách sản phẩm --%>
<c:if test="${(empty stats || stats.totalCount == null || stats.totalCount == 0 || (activeCount == 0 && lowStockCount == 0 && outOfStockCount == 0)) && not empty products}">
    <c:set var="totalCount" value="${fn:length(products)}"/>
    <c:set var="activeCount" value="0"/>
    <c:set var="inactiveCount" value="0"/>
    <c:set var="outOfStockCount" value="0"/>
    <c:set var="lowStockCount" value="0"/>
    <c:set var="coldChainCount" value="0"/>
    <c:set var="freeShippingCount" value="0"/>
    <c:forEach var="p" items="${products}">
        <c:if test="${p.status}"><c:set var="activeCount" value="${activeCount + 1}"/></c:if>
        <c:if test="${!p.status}"><c:set var="inactiveCount" value="${inactiveCount + 1}"/></c:if>
        <c:if test="${p.stock <= 0}"><c:set var="outOfStockCount" value="${outOfStockCount + 1}"/></c:if>
        <c:if test="${p.stock > 0 && p.stock <= 20}"><c:set var="lowStockCount" value="${lowStockCount + 1}"/></c:if>
        <c:if test="${p.storageType == 'COLD_CHAIN'}"><c:set var="coldChainCount" value="${coldChainCount + 1}"/></c:if>
        <c:if test="${p.isFreeShipping}"><c:set var="freeShippingCount" value="${freeShippingCount + 1}"/></c:if>
    </c:forEach>
</c:if>
<!DOCTYPE html>
<html class="light" lang="vi">
<head>
    <meta charset="utf-8"/>
    <meta content="width=device-width, initial-scale=1.0" name="viewport"/>
    <title>Fruitables - Quản lý Sản phẩm</title>

    <link rel="stylesheet" href="${pageContext.request.contextPath}/assets/web/css/style.css">
    <script src="https://cdn.tailwindcss.com?plugins=forms,container-queries"></script>
    <script src="${pageContext.request.contextPath}/assets/web/js/tailwind-config.js"></script>
</head>
<body class="bg-background text-on-surface font-body-md text-body-md flex h-screen overflow-hidden">

<!-- Toast Notification Container -->
<div id="toast-container" class="fixed top-5 right-5 z-50 flex flex-col gap-3 pointer-events-none"></div>

<!-- SIDEBAR CHUẨN ĐỒNG BỘ -->
<jsp:include page="/WEB-INF/views/components/admin-sidebar.jsp" />


<!-- Main Content -->
<main class="flex-1 flex flex-col h-screen overflow-hidden">

    <!-- Header -->
    <header class="h-20 bg-surface flex items-center justify-between px-margin-desktop shadow-[0px_4px_20px_rgba(0,0,0,0.05)] z-10 flex-shrink-0">
        <div class="flex items-center gap-3">
            <div class="w-10 h-10 bg-primary-container text-primary rounded-xl flex items-center justify-center font-bold">
                <span class="material-symbols-outlined">inventory_2</span>
            </div>
            <div>
                <h2 class="font-headline-md text-lg font-bold text-on-surface">Quản lý Kho Hàng & Sản Phẩm</h2>
                <p class="text-xs text-on-surface-variant">Lọc theo danh mục, giá bán, mức tồn kho và trạng thái mở bán</p>
            </div>
        </div>

        <div class="flex items-center gap-4 flex-shrink-0">
            <span class="font-label-bold text-label-bold mr-2 text-sm max-w-[160px] truncate whitespace-nowrap" title="${sessionScope.USERMODEL.fullName != null ? sessionScope.USERMODEL.fullName : 'Admin'}">${sessionScope.USERMODEL.fullName != null ? sessionScope.USERMODEL.fullName : 'Admin'}</span>
            <a href="${pageContext.request.contextPath}/logout" class="p-2 text-error hover:bg-error-container rounded-full transition-colors flex items-center flex-shrink-0" title="Đăng xuất">
                <span class="material-symbols-outlined">logout</span>
            </a>
        </div>
    </header>

    <!-- Scrollable Content Area -->
    <div class="flex-1 overflow-y-auto p-margin-mobile md:p-margin-desktop bg-[#f8fafc] space-y-6">

        <!-- THỐNG KÊ NHANH (METRIC CARDS) -->
        <div class="grid grid-cols-2 sm:grid-cols-2 lg:grid-cols-5 gap-4">
            <!-- Thẻ 1: Tổng sản phẩm -->
            <a href="${pageContext.request.contextPath}/admin/products" class="bg-surface-container-lowest p-4 rounded-2xl border border-outline-variant shadow-xs hover:shadow-md transition-all group">
                <div class="flex items-center justify-between mb-2">
                    <span class="text-xs font-semibold text-on-surface-variant">Tổng sản phẩm</span>
                    <span class="w-8 h-8 rounded-lg bg-primary/10 text-primary flex items-center justify-center group-hover:scale-110 transition-transform">
                        <span class="material-symbols-outlined text-[18px]">inventory_2</span>
                    </span>
                </div>
                <div class="font-headline-md text-2xl font-black text-on-surface">
                    <c:out value="${totalCount}"/>
                </div>
                <span class="text-[11px] text-primary font-medium mt-1 inline-block">Toàn bộ kho hàng</span>
            </a>

            <!-- Thẻ 2: Đang mở bán -->
            <a href="${pageContext.request.contextPath}/admin/products?status=ACTIVE" class="bg-surface-container-lowest p-4 rounded-2xl border border-outline-variant shadow-xs hover:shadow-md transition-all group">
                <div class="flex items-center justify-between mb-2">
                    <span class="text-xs font-semibold text-on-surface-variant">Đang mở bán</span>
                    <span class="w-8 h-8 rounded-lg bg-emerald-100 text-emerald-600 flex items-center justify-center group-hover:scale-110 transition-transform">
                        <span class="material-symbols-outlined text-[18px]">check_circle</span>
                    </span>
                </div>
                <div class="font-headline-md text-2xl font-black text-emerald-600">
                    <c:out value="${activeCount}"/>
                </div>
                <span class="text-[11px] text-emerald-600 font-medium mt-1 inline-block">Khách có thể mua</span>
            </a>

            <!-- Thẻ 3: Sắp hết hàng (1-20) -->
            <a href="${pageContext.request.contextPath}/admin/products?stockStatus=LOW_STOCK" class="bg-surface-container-lowest p-4 rounded-2xl border border-outline-variant shadow-xs hover:shadow-md transition-all group">
                <div class="flex items-center justify-between mb-2">
                    <span class="text-xs font-semibold text-on-surface-variant">Sắp hết hàng</span>
                    <span class="w-8 h-8 rounded-lg bg-amber-100 text-amber-600 flex items-center justify-center group-hover:scale-110 transition-transform">
                        <span class="material-symbols-outlined text-[18px]">warning</span>
                    </span>
                </div>
                <div class="font-headline-md text-2xl font-black text-amber-600">
                    <c:out value="${lowStockCount}"/>
                </div>
                <span class="text-[11px] text-amber-600 font-medium mt-1 inline-block">Tồn kho ≤ 20 cái</span>
            </a>

            <!-- Thẻ 4: Hết hàng -->
            <a href="${pageContext.request.contextPath}/admin/products?stockStatus=OUT_OF_STOCK" class="bg-surface-container-lowest p-4 rounded-2xl border border-outline-variant shadow-xs hover:shadow-md transition-all group">
                <div class="flex items-center justify-between mb-2">
                    <span class="text-xs font-semibold text-on-surface-variant">Đã hết hàng</span>
                    <span class="w-8 h-8 rounded-lg bg-rose-100 text-rose-600 flex items-center justify-center group-hover:scale-110 transition-transform">
                        <span class="material-symbols-outlined text-[18px]">remove_shopping_cart</span>
                    </span>
                </div>
                <div class="font-headline-md text-2xl font-black text-rose-600">
                    <c:out value="${outOfStockCount}"/>
                </div>
                <span class="text-[11px] text-rose-600 font-medium mt-1 inline-block">Cần nhập thêm</span>
            </a>

            <!-- Thẻ 5: Vận chuyển đặc thù -->
            <a href="${pageContext.request.contextPath}/admin/products?storageType=COLD_CHAIN" class="bg-surface-container-lowest p-4 rounded-2xl border border-outline-variant shadow-xs hover:shadow-md transition-all group col-span-2 sm:col-span-2 lg:col-span-1">
                <div class="flex items-center justify-between mb-2">
                    <span class="text-xs font-semibold text-on-surface-variant">Chuỗi lạnh / Ship</span>
                    <span class="w-8 h-8 rounded-lg bg-sky-100 text-sky-600 flex items-center justify-center group-hover:scale-110 transition-transform">
                        <span class="material-symbols-outlined text-[18px]">ac_unit</span>
                    </span>
                </div>
                <div class="font-headline-md text-2xl font-black text-sky-600">
                    <c:out value="${coldChainCount}"/>
                </div>
                <span class="text-[11px] text-sky-600 font-medium mt-1 inline-block">Ướp lạnh / Freeship</span>
            </a>
        </div>

        <!-- BỘ LỌC ĐA TIÊU CHÍ (THEO DANH MỤC, THEO GIÁ, THEO TỒN KHO, TRẠNG THÁI) -->
        <div class="bg-surface-container-lowest p-6 rounded-2xl border border-outline-variant shadow-sm space-y-4">
            <div class="flex flex-col sm:flex-row justify-between items-start sm:items-center gap-4 pb-3 border-b border-surface-variant">
                <div class="flex items-center gap-2">
                    <span class="material-symbols-outlined text-primary text-xl">tune</span>
                    <h3 class="font-headline-md font-bold text-base text-on-surface">Bộ lọc & Phân loại sản phẩm</h3>
                    <span class="px-2.5 py-0.5 rounded-full text-xs font-bold bg-primary/10 text-primary">
                        Tìm thấy ${fn:length(products)} kết quả
                    </span>
                </div>

                <a href="${pageContext.request.contextPath}/admin/products/add" class="flex items-center gap-2 bg-primary hover:bg-[#6ba306] text-white px-5 py-2.5 rounded-full font-label-bold text-xs shadow-md transition-all hover:-translate-y-0.5 whitespace-nowrap">
                    <span class="material-symbols-outlined text-[18px]">add</span>
                    Thêm sản phẩm mới
                </a>
            </div>

            <!-- TAB LỌC NHANH TRẠNG THÁI -->
            <div class="flex items-center gap-2 overflow-x-auto pb-1 text-xs font-semibold">
                <a href="${pageContext.request.contextPath}/admin/products"
                   class="px-3.5 py-1.5 rounded-full transition-colors whitespace-nowrap ${empty param.status && empty param.stockStatus && empty param.storageType ? 'bg-primary text-white shadow-xs' : 'bg-surface-container text-on-surface-variant hover:bg-surface-container-high'}">
                    Tất cả (${totalCount})
                </a>
                <a href="${pageContext.request.contextPath}/admin/products?status=ACTIVE"
                   class="px-3.5 py-1.5 rounded-full transition-colors whitespace-nowrap ${param.status == 'ACTIVE' ? 'bg-emerald-600 text-white shadow-xs' : 'bg-surface-container text-on-surface-variant hover:bg-surface-container-high'}">
                    Đang mở bán (${activeCount})
                </a>
                <a href="${pageContext.request.contextPath}/admin/products?stockStatus=LOW_STOCK"
                   class="px-3.5 py-1.5 rounded-full transition-colors whitespace-nowrap ${param.stockStatus == 'LOW_STOCK' ? 'bg-amber-500 text-white shadow-xs' : 'bg-surface-container text-on-surface-variant hover:bg-surface-container-high'}">
                    Sắp hết hàng (${lowStockCount})
                </a>
                <a href="${pageContext.request.contextPath}/admin/products?stockStatus=OUT_OF_STOCK"
                   class="px-3.5 py-1.5 rounded-full transition-colors whitespace-nowrap ${param.stockStatus == 'OUT_OF_STOCK' ? 'bg-rose-600 text-white shadow-xs' : 'bg-surface-container text-on-surface-variant hover:bg-surface-container-high'}">
                    Đã hết hàng (${outOfStockCount})
                </a>
                <a href="${pageContext.request.contextPath}/admin/products?status=INACTIVE"
                   class="px-3.5 py-1.5 rounded-full transition-colors whitespace-nowrap ${param.status == 'INACTIVE' ? 'bg-slate-700 text-white shadow-xs' : 'bg-surface-container text-on-surface-variant hover:bg-surface-container-high'}">
                    Tạm ngưng (${inactiveCount})
                </a>
                <a href="${pageContext.request.contextPath}/admin/products?storageType=COLD_CHAIN"
                   class="px-3.5 py-1.5 rounded-full transition-colors whitespace-nowrap ${param.storageType == 'COLD_CHAIN' ? 'bg-sky-600 text-white shadow-xs' : 'bg-surface-container text-on-surface-variant hover:bg-surface-container-high'}">
                    ❄️ Chuỗi lạnh (${coldChainCount})
                </a>
                <a href="${pageContext.request.contextPath}/admin/products?storageType=FREE_SHIPPING"
                   class="px-3.5 py-1.5 rounded-full transition-colors whitespace-nowrap ${param.storageType == 'FREE_SHIPPING' ? 'bg-primary text-white shadow-xs' : 'bg-surface-container text-on-surface-variant hover:bg-surface-container-high'}">
                    ⚡ Có Freeship (${freeShippingCount})
                </a>
            </div>

            <!-- FORM BỘ LỌC CHI TIẾT -->
            <form action="${pageContext.request.contextPath}/admin/products" method="GET" class="space-y-4 pt-1">
                <div class="grid grid-cols-1 sm:grid-cols-2 md:grid-cols-3 lg:grid-cols-6 gap-3">
                    <!-- 1. Tìm kiếm theo tên / Mã SP -->
                    <div class="lg:col-span-2">
                        <label class="block text-[11px] font-bold text-on-surface-variant uppercase tracking-wider mb-1">
                            Tìm kiếm sản phẩm
                        </label>
                        <div class="relative">
                            <input type="text" name="keyword" value="<c:out value='${keyword}'/>" placeholder="Tên sản phẩm, Mã #PRD-..."
                                   class="w-full pl-9 pr-3 py-2 text-xs rounded-xl border border-outline-variant bg-surface-container-low focus:bg-surface focus:border-primary outline-none transition-all">
                            <span class="material-symbols-outlined text-[16px] text-on-surface-variant absolute left-2.5 top-1/2 -translate-y-1/2">search</span>
                        </div>
                    </div>

                    <!-- 2. Lọc theo danh mục -->
                    <div>
                        <label class="block text-[11px] font-bold text-on-surface-variant uppercase tracking-wider mb-1">
                            Danh mục
                        </label>
                        <select name="categoryId" class="w-full px-3 py-2 text-xs rounded-xl border border-outline-variant bg-surface-container-low focus:bg-surface focus:border-primary outline-none transition-all">
                            <option value="ALL">-- Tất cả danh mục --</option>
                            <c:forEach var="cat" items="${categories}">
                                <option value="${cat.id}" ${selectedCategoryId == cat.id ? 'selected' : ''}>
                                    <c:out value="${cat.name}"/>
                                </option>
                            </c:forEach>
                        </select>
                    </div>

                    <!-- 3. Lọc theo mức độ tồn kho -->
                    <div>
                        <label class="block text-[11px] font-bold text-on-surface-variant uppercase tracking-wider mb-1">
                            Mức tồn kho
                        </label>
                        <select name="stockStatus" class="w-full px-3 py-2 text-xs rounded-xl border border-outline-variant bg-surface-container-low focus:bg-surface focus:border-primary outline-none transition-all">
                            <option value="ALL" ${selectedStockStatus == 'ALL' || empty selectedStockStatus ? 'selected' : ''}>Tất cả mức tồn kho</option>
                            <option value="IN_STOCK" ${selectedStockStatus == 'IN_STOCK' ? 'selected' : ''}>🟢 Còn hàng dồi dào (>20)</option>
                            <option value="LOW_STOCK" ${selectedStockStatus == 'LOW_STOCK' ? 'selected' : ''}>🟡 Sắp hết hàng (1-20)</option>
                            <option value="OUT_OF_STOCK" ${selectedStockStatus == 'OUT_OF_STOCK' ? 'selected' : ''}>🔴 Đã hết hàng (0)</option>
                        </select>
                    </div>

                    <!-- 4. Lọc theo trạng thái kinh doanh -->
                    <div>
                        <label class="block text-[11px] font-bold text-on-surface-variant uppercase tracking-wider mb-1">
                            Trạng thái bán
                        </label>
                        <select name="status" class="w-full px-3 py-2 text-xs rounded-xl border border-outline-variant bg-surface-container-low focus:bg-surface focus:border-primary outline-none transition-all">
                            <option value="ALL" ${selectedStatus == 'ALL' || empty selectedStatus ? 'selected' : ''}>Tất cả trạng thái</option>
                            <option value="ACTIVE" ${selectedStatus == 'ACTIVE' ? 'selected' : ''}>Đang mở bán</option>
                            <option value="INACTIVE" ${selectedStatus == 'INACTIVE' ? 'selected' : ''}>Tạm ngưng bán</option>
                        </select>
                    </div>

                    <!-- 5. Lọc theo quy cách vận chuyển -->
                    <div>
                        <label class="block text-[11px] font-bold text-on-surface-variant uppercase tracking-wider mb-1">
                            Vận chuyển & Bảo quản
                        </label>
                        <select name="storageType" class="w-full px-3 py-2 text-xs rounded-xl border border-outline-variant bg-surface-container-low focus:bg-surface focus:border-primary outline-none transition-all">
                            <option value="ALL" ${selectedStorageType == 'ALL' || empty selectedStorageType ? 'selected' : ''}>Tất cả quy cách</option>
                            <option value="NORMAL" ${selectedStorageType == 'NORMAL' ? 'selected' : ''}>Nhiệt độ phòng thường</option>
                            <option value="COLD_CHAIN" ${selectedStorageType == 'COLD_CHAIN' ? 'selected' : ''}>❄️ Chuỗi lạnh / Ướp đá</option>
                            <option value="FRAGILE_GIFT" ${selectedStorageType == 'FRAGILE_GIFT' ? 'selected' : ''}>🎁 Dễ vỡ / Hộp quà</option>
                            <option value="FREE_SHIPPING" ${selectedStorageType == 'FREE_SHIPPING' ? 'selected' : ''}>⚡ Có hỗ trợ Freeship</option>
                        </select>
                    </div>
                </div>

                <!-- HÀNG THỨ 2: LỌC THEO GIÁ VÀ SẮP XẾP -->
                <div class="grid grid-cols-1 sm:grid-cols-2 md:grid-cols-4 lg:grid-cols-12 gap-3 items-end pt-1">
                    <!-- Khoảng giá nhanh -->
                    <div class="lg:col-span-3">
                        <label class="block text-[11px] font-bold text-on-surface-variant uppercase tracking-wider mb-1">
                            Khoảng giá nhanh
                        </label>
                        <select name="priceRange" class="w-full px-3 py-2 text-xs rounded-xl border border-outline-variant bg-surface-container-low focus:bg-surface focus:border-primary outline-none transition-all">
                            <option value="">-- Mọi mức giá --</option>
                            <option value="under50k" ${selectedPriceRange == 'under50k' ? 'selected' : ''}>Dưới 50.000 ₫</option>
                            <option value="50k-200k" ${selectedPriceRange == '50k-200k' ? 'selected' : ''}>50.000 ₫ - 200.000 ₫</option>
                            <option value="200k-500k" ${selectedPriceRange == '200k-500k' ? 'selected' : ''}>200.000 ₫ - 500.000 ₫</option>
                            <option value="over500k" ${selectedPriceRange == 'over500k' ? 'selected' : ''}>Trên 500.000 ₫</option>
                        </select>
                    </div>

                    <!-- Giá tối thiểu tùy chỉnh -->
                    <div class="lg:col-span-2">
                        <label class="block text-[11px] font-bold text-on-surface-variant uppercase tracking-wider mb-1">
                            Giá từ (VNĐ)
                        </label>
                        <input type="number" name="minPrice" value="${minPrice}" placeholder="VD: 100000" min="0" step="10000"
                               class="w-full px-3 py-2 text-xs rounded-xl border border-outline-variant bg-surface-container-low focus:bg-surface focus:border-primary outline-none transition-all">
                    </div>

                    <!-- Giá tối đa tùy chỉnh -->
                    <div class="lg:col-span-2">
                        <label class="block text-[11px] font-bold text-on-surface-variant uppercase tracking-wider mb-1">
                            Đến giá (VNĐ)
                        </label>
                        <input type="number" name="maxPrice" value="${maxPrice}" placeholder="VD: 500000" min="0" step="10000"
                               class="w-full px-3 py-2 text-xs rounded-xl border border-outline-variant bg-surface-container-low focus:bg-surface focus:border-primary outline-none transition-all">
                    </div>

                    <!-- Sắp xếp theo -->
                    <div class="lg:col-span-3">
                        <label class="block text-[11px] font-bold text-on-surface-variant uppercase tracking-wider mb-1">
                            Sắp xếp thứ tự
                        </label>
                        <select name="sort" class="w-full px-3 py-2 text-xs rounded-xl border border-outline-variant bg-surface-container-low focus:bg-surface focus:border-primary outline-none transition-all">
                            <option value="newest" ${selectedSort == 'newest' ? 'selected' : ''}>Mới nhất (Mặc định)</option>
                            <option value="oldest" ${selectedSort == 'oldest' ? 'selected' : ''}>Cũ nhất</option>
                            <option value="price_asc" ${selectedSort == 'price_asc' ? 'selected' : ''}>Giá bán: Thấp đến Cao</option>
                            <option value="price_desc" ${selectedSort == 'price_desc' ? 'selected' : ''}>Giá bán: Cao đến Thấp</option>
                            <option value="stock_asc" ${selectedSort == 'stock_asc' ? 'selected' : ''}>Tồn kho: Thấp nhất trước</option>
                            <option value="stock_desc" ${selectedSort == 'stock_desc' ? 'selected' : ''}>Tồn kho: Cao nhất trước</option>
                            <option value="name_asc" ${selectedSort == 'name_asc' ? 'selected' : ''}>Tên sản phẩm: A -> Z</option>
                        </select>
                    </div>

                    <!-- Nút bấm Lọc & Reset -->
                    <div class="lg:col-span-2 flex items-center gap-2">
                        <button type="submit" class="flex-1 py-2 px-3 bg-primary hover:bg-[#6ba306] text-white text-xs font-bold rounded-xl shadow-xs transition-all flex items-center justify-center gap-1">
                            <span class="material-symbols-outlined text-[16px]">filter_alt</span> Lọc
                        </button>
                        <a href="${pageContext.request.contextPath}/admin/products" class="py-2 px-3 bg-surface-container hover:bg-surface-variant text-on-surface text-xs font-bold rounded-xl border border-outline-variant transition-all flex items-center justify-center gap-1" title="Đặt lại bộ lọc">
                            <span class="material-symbols-outlined text-[16px]">restart_alt</span>
                        </a>
                    </div>
                </div>
            </form>
        </div>

        <!-- BẢNG DỮ LIỆU SẢN PHẨM -->
        <div class="bg-surface-container-lowest rounded-2xl shadow-sm border border-outline-variant overflow-hidden">
            <div class="overflow-x-auto">
                <table class="w-full text-left border-collapse">
                    <thead>
                    <tr class="border-b border-surface-variant bg-surface-container-low text-on-surface-variant font-label-bold text-xs uppercase tracking-wider">
                        <th class="py-3.5 px-3">Mã SP</th>
                        <th class="py-3.5 px-3">Sản phẩm</th>
                        <th class="py-3.5 px-3">Danh mục</th>
                        <th class="py-3.5 px-3">Giá bán</th>
                        <th class="py-3.5 px-3">Tồn kho</th>
                        <th class="py-3.5 px-3">Quy cách</th>
                        <th class="py-3.5 px-3">Trạng thái</th>
                        <th class="py-3.5 px-3 text-center sticky right-0 bg-surface-container-low z-10 shadow-[-6px_0_12px_-6px_rgba(0,0,0,0.08)]">Thao tác</th>
                    </tr>
                    </thead>
                    <tbody class="divide-y divide-surface-variant text-sm">
                    <c:forEach var="item" items="${products}">
                        <tr class="group hover:bg-surface-container/50 transition-colors">
                            <!-- Mã sản phẩm -->
                            <td class="py-3.5 px-3 font-mono text-xs font-bold text-primary whitespace-nowrap">
                                #PRD-<c:out value="${item.id}"/>
                            </td>

                            <!-- Hình ảnh & Tên sản phẩm -->
                            <td class="py-3.5 px-3 max-w-[230px]">
                                <div class="flex items-center gap-2.5">
                                    <div class="w-11 h-11 rounded-xl bg-surface-container overflow-hidden border border-outline-variant flex-shrink-0 relative">
                                        <img class="w-full h-full object-cover" src="${not empty item.imageUrl ? item.imageUrl : pageContext.request.contextPath.concat('/assets/uploads/no-image.svg')}" onerror="this.onerror=null;this.src='${pageContext.request.contextPath}/assets/uploads/no-image.svg';" alt="${item.name}"/>
                                        <c:if test="${item.isFreeShipping}">
                                            <span class="absolute top-0 right-0 bg-primary text-white text-[8px] px-1 rounded-bl font-bold">Free</span>
                                        </c:if>
                                    </div>
                                    <div class="min-w-0">
                                        <a href="${pageContext.request.contextPath}/product-detail?id=${item.id}" target="_blank"
                                           class="font-label-bold text-on-surface hover:text-primary transition-colors line-clamp-1 block text-sm" title="${item.name}">
                                            <c:out value="${item.name}"/>
                                        </a>
                                        <span class="text-[11px] text-on-surface-variant block">
                                            Trọng lượng: <c:out value="${item.weightGram != null ? item.weightGram : 500}"/>g
                                        </span>
                                        <c:if test="${not empty item.origin}">
                                            <span class="text-[11px] text-emerald-700 font-medium block truncate max-w-[175px]" title="${item.origin}">
                                                📍 <c:out value="${item.origin}"/><c:if test="${not empty item.certification}"> · <c:out value="${item.certification}"/></c:if>
                                            </span>
                                        </c:if>
                                    </div>
                                </div>
                            </td>

                            <!-- Danh mục -->
                            <td class="py-3.5 px-3 max-w-[140px]">
                                <span class="inline-block px-2 py-1 rounded-lg text-[11px] font-medium bg-surface-container text-on-surface-variant leading-snug">
                                    <c:out value="${item.categoryName != null ? item.categoryName : 'Khác'}"/>
                                </span>
                            </td>

                            <!-- Giá bán & Giá khuyến mãi -->
                            <td class="py-3.5 px-3 whitespace-nowrap">
                                <c:choose>
                                    <c:when test="${item.discountPrice != null && item.discountPrice > 0}">
                                        <div class="font-price-tag font-bold text-primary text-sm">
                                            <fmt:formatNumber value="${item.discountPrice}" type="number" groupingUsed="true"/> ₫
                                        </div>
                                        <div class="line-through text-xs text-on-surface-variant/70">
                                            <fmt:formatNumber value="${item.price}" type="number" groupingUsed="true"/> ₫
                                        </div>
                                    </c:when>
                                    <c:otherwise>
                                        <div class="font-price-tag font-bold text-on-surface text-sm">
                                            <fmt:formatNumber value="${item.price}" type="number" groupingUsed="true"/> ₫
                                        </div>
                                    </c:otherwise>
                                </c:choose>
                                <c:if test="${item.taxRate != null && item.taxRate > 0}">
                                    <span class="text-[10px] text-error font-medium block">VAT: +${item.taxRate}%</span>
                                </c:if>
                            </td>

                            <!-- Mức tồn kho với Badge trực quan -->
                            <td class="py-3.5 px-3 whitespace-nowrap">
                                <c:choose>
                                    <c:when test="${item.stock > 20}">
                                        <span class="inline-flex items-center gap-1 px-2 py-1 rounded-full text-xs font-bold bg-emerald-50 text-emerald-700 border border-emerald-200">
                                            <span class="w-1.5 h-1.5 rounded-full bg-emerald-500"></span>
                                            Còn <c:out value="${item.stock}"/>
                                        </span>
                                    </c:when>
                                    <c:when test="${item.stock > 0}">
                                        <span class="inline-flex items-center gap-1 px-2 py-1 rounded-full text-xs font-bold bg-amber-50 text-amber-700 border border-amber-200">
                                            <span class="w-1.5 h-1.5 rounded-full bg-amber-500 animate-pulse"></span>
                                            Còn <c:out value="${item.stock}"/>
                                        </span>
                                    </c:when>
                                    <c:otherwise>
                                        <span class="inline-flex items-center gap-1 px-2 py-1 rounded-full text-xs font-bold bg-rose-50 text-rose-700 border border-rose-200">
                                            <span class="w-1.5 h-1.5 rounded-full bg-rose-500"></span>
                                            Hết (0)
                                        </span>
                                    </c:otherwise>
                                </c:choose>
                            </td>

                            <!-- Quy cách bảo quản & vận chuyển -->
                            <td class="py-3.5 px-3 whitespace-nowrap">
                                <c:choose>
                                    <c:when test="${item.storageType == 'COLD_CHAIN'}">
                                        <span class="inline-flex items-center gap-1 text-xs font-semibold text-sky-700 bg-sky-50 px-2 py-0.5 rounded-md border border-sky-200">
                                            ❄️ Chuỗi lạnh
                                        </span>
                                    </c:when>
                                    <c:when test="${item.storageType == 'FRAGILE_GIFT'}">
                                        <span class="inline-flex items-center gap-1 text-xs font-semibold text-purple-700 bg-purple-50 px-2 py-0.5 rounded-md border border-purple-200">
                                            🎁 Hộp quà
                                        </span>
                                    </c:when>
                                    <c:otherwise>
                                        <span class="text-xs text-on-surface-variant">Thường</span>
                                    </c:otherwise>
                                </c:choose>
                            </td>

                            <!-- Trạng thái kinh doanh & Nút Toggle nhanh -->
                            <td class="py-3.5 px-3 whitespace-nowrap">
                                <a href="${pageContext.request.contextPath}/admin/products/toggle-status?id=${item.id}"
                                   class="inline-flex items-center gap-1 px-2.5 py-1 rounded-full text-xs font-bold transition-all ${item.status ? 'bg-emerald-100 text-emerald-700 hover:bg-emerald-200' : 'bg-slate-200 text-slate-700 hover:bg-slate-300'}"
                                   title="Bấm để ${item.status ? 'ngừng bán' : 'mở bán lại'}">
                                    <span class="material-symbols-outlined text-[14px]">${item.status ? 'toggle_on' : 'toggle_off'}</span>
                                    <span>${item.status ? 'Đang bán' : 'Ngừng bán'}</span>
                                </a>
                            </td>

                            <!-- Nút thao tác Sửa / Xóa -->
                            <td class="py-3.5 px-3 text-center whitespace-nowrap sticky right-0 bg-surface-container-lowest group-hover:bg-surface-container z-10 shadow-[-6px_0_12px_-6px_rgba(0,0,0,0.08)]">
                                <div class="flex items-center justify-center gap-1.5">
                                    <a href="${pageContext.request.contextPath}/admin/products/edit?id=${item.id}"
                                       class="w-8 h-8 rounded-lg bg-sky-50 border border-sky-200 hover:bg-primary hover:border-primary hover:text-white text-sky-700 flex items-center justify-center transition-all shadow-xs"
                                       title="Chỉnh sửa sản phẩm">
                                        <span class="material-symbols-outlined text-[18px]">edit</span>
                                    </a>
                                    <a href="${pageContext.request.contextPath}/admin/products/delete?id=${item.id}"
                                       data-product-name="<c:out value='${item.name}'/>"
                                       onclick="return confirmDeleteProduct(this);"
                                       class="w-8 h-8 rounded-lg bg-rose-50 border border-rose-200 hover:bg-error hover:border-error hover:text-white text-rose-600 flex items-center justify-center transition-all shadow-xs"
                                       title="Xóa / Ngừng bán sản phẩm">
                                        <span class="material-symbols-outlined text-[18px]">delete</span>
                                    </a>
                                </div>
                            </td>
                        </tr>
                    </c:forEach>

                    <!-- Khối thông báo nếu không có kết quả lọc -->
                    <c:if test="${empty products}">
                        <tr>
                            <td colspan="8" class="py-16 text-center text-on-surface-variant">
                                <div class="w-16 h-16 bg-surface-container rounded-full flex items-center justify-center mx-auto mb-3 text-outline">
                                    <span class="material-symbols-outlined text-[36px]">filter_list_off</span>
                                </div>
                                <h4 class="font-headline-md text-base font-bold text-on-surface mb-1">Không tìm thấy sản phẩm nào phù hợp</h4>
                                <p class="text-xs text-on-surface-variant mb-4">Vui lòng thử điều chỉnh các tiêu chí tìm kiếm hoặc xóa bộ lọc để xem toàn bộ kho hàng.</p>
                                <a href="${pageContext.request.contextPath}/admin/products" class="inline-flex items-center gap-1.5 px-4 py-2 rounded-full bg-primary text-white text-xs font-bold hover:bg-[#6ba306] transition-colors shadow-xs">
                                    <span class="material-symbols-outlined text-sm">restart_alt</span> Xem tất cả sản phẩm
                                </a>
                            </td>
                        </tr>
                    </c:if>
                    </tbody>
                </table>
            </div>
        </div>
    </div>
</main>

<!-- Script: Confirm Delete & Toast Notification (Bắt tham số URL) -->
<script>
    function confirmDeleteProduct(el) {
        const productName = el.getAttribute('data-product-name') || '';
        return confirm(
            'Bạn có chắc chắn muốn xóa sản phẩm "' + productName + '"?\n' +
            'Nếu sản phẩm đã từng có đơn hàng, phiếu nhập kho hoặc đánh giá, hệ thống sẽ tự động chuyển sang trạng thái Ngừng bán để bảo toàn dữ liệu.'
        );
    }

    document.addEventListener('DOMContentLoaded', function() {
        const urlParams = new URLSearchParams(window.location.search);
        const message = urlParams.get('message');

        if (message) {
            let toastText = '';
            let toastType = 'success';

            if (message === 'Success') toastText = 'Thêm sản phẩm thành công!';
            else if (message === 'UpdateSuccess') toastText = 'Cập nhật sản phẩm thành công!';
            else if (message === 'DeleteHardSuccess') toastText = 'Đã xóa vĩnh viễn sản phẩm khỏi hệ thống!';
            else if (message === 'DeleteSoftSuccess') {
                toastText = 'Sản phẩm đã có dữ liệu đơn hàng/kho/đánh giá nên đã được chuyển sang trạng thái Ngừng bán!';
                toastType = 'warning';
            }
            else if (message === 'DeleteSuccess') toastText = 'Đã xử lý xóa/ngừng bán sản phẩm thành công!';
            else if (message === 'DeleteError' || message === 'Error') {
                toastText = message === 'DeleteError'
                    ? 'Không tìm thấy sản phẩm hoặc có lỗi xảy ra khi xóa sản phẩm!'
                    : 'Có lỗi xảy ra trong quá trình xử lý!';
                toastType = 'error';
            }

            if (toastText !== '') {
                showToast(toastText, toastType);
                window.history.replaceState({}, document.title, window.location.pathname);
            }
        }

        function showToast(text, type) {
            const container = document.getElementById('toast-container');
            const toast = document.createElement('div');

            let bgColor = 'bg-primary';
            let icon = 'check_circle';
            if (type === 'error') {
                bgColor = 'bg-error';
                icon = 'error';
            } else if (type === 'warning') {
                bgColor = 'bg-amber-600';
                icon = 'info';
            }

            toast.className = `px-6 py-4 rounded-xl shadow-xl text-white font-label-bold transition-all duration-300 transform translate-y-[-100%] opacity-0 flex items-center gap-3 max-w-lg ` + bgColor;
            const iconSpan = document.createElement('span');
            iconSpan.className = 'material-symbols-outlined text-[24px] shrink-0';
            iconSpan.textContent = icon;
            const textSpan = document.createElement('span');
            textSpan.textContent = text;
            toast.appendChild(iconSpan);
            toast.appendChild(textSpan);

            container.appendChild(toast);

            requestAnimationFrame(() => {
                toast.classList.remove('translate-y-[-100%]', 'opacity-0');
                toast.classList.add('translate-y-0', 'opacity-100');
            });

            setTimeout(() => {
                toast.classList.remove('translate-y-0', 'opacity-100');
                toast.classList.add('translate-y-[-100%]', 'opacity-0');
                setTimeout(() => toast.remove(), 300);
            }, 4500);
        }
    });
</script>
</body>
</html>