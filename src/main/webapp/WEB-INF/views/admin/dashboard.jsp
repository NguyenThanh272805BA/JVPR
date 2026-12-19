<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ taglib prefix="c" uri="http://java.sun.com/jsp/jstl/core" %>
<%@ taglib prefix="fmt" uri="http://java.sun.com/jsp/jstl/fmt" %>
<!DOCTYPE html>
<html class="light" lang="vi">
<head>
    <meta charset="utf-8"/>
    <meta content="width=device-width, initial-scale=1.0" name="viewport"/>
    <title>Bảng điều khiển - Fruitables Admin</title>

    <link rel="stylesheet" href="${pageContext.request.contextPath}/assets/web/css/style.css">
    <script src="https://cdn.tailwindcss.com?plugins=forms,container-queries"></script>
    <script src="${pageContext.request.contextPath}/assets/web/js/tailwind-config.js"></script>
    <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
    <script src="https://cdn.jsdelivr.net/npm/marked/marked.min.js"></script>

    <style>
        .chart-card {
            background-color: #ffffff;
            border-radius: 1rem;
            border: 1px solid #e2e8f0;
            padding: 1.25rem;
            box-shadow: 0 1px 3px 0 rgba(0, 0, 0, 0.05);
            transition: all 0.2s ease;
        }
        .chart-card:hover {
            box-shadow: 0 4px 12px 0 rgba(0, 0, 0, 0.07);
        }
        .chart-card select {
            padding-left: 0.65rem !important;
            padding-right: 2rem !important;
            background-position: right 0.5rem center !important;
            border-radius: 0.5rem !important;
            line-height: 1.35 !important;
        }

        /* Định dạng giao diện cao cấp cho kết quả AI Phân tích */
        #aiReportContent {
            font-size: 0.8125rem;
            line-height: 1.7;
            color: #cbd5e1;
        }
        #aiReportContent h2 {
            font-size: 1.15rem;
            font-weight: 800;
            color: #34d399;
            margin-top: 1.25rem;
            margin-bottom: 0.6rem;
            padding-bottom: 0.35rem;
            border-bottom: 1px solid rgba(52, 211, 153, 0.25);
            display: flex;
            align-items: center;
            gap: 0.5rem;
        }
        #aiReportContent h3 {
            font-size: 1rem;
            font-weight: 700;
            color: #f8fafc;
            margin-top: 1rem;
            margin-bottom: 0.4rem;
        }
        #aiReportContent h4 {
            font-size: 0.875rem;
            font-weight: 600;
            color: #6ee7b7;
            margin-top: 0.75rem;
            margin-bottom: 0.3rem;
        }
        #aiReportContent p {
            margin-bottom: 0.65rem;
        }
        #aiReportContent ul {
            list-style-type: none;
            padding-left: 0;
            margin-bottom: 0.75rem;
        }
        #aiReportContent ul > li {
            position: relative;
            padding-left: 1.25rem;
            margin-bottom: 0.4rem;
            color: #cbd5e1;
        }
        #aiReportContent ul > li::before {
            content: "•";
            position: absolute;
            left: 0.25rem;
            top: 0;
            color: #10b981;
            font-weight: bold;
            font-size: 1.1rem;
        }
        #aiReportContent ol {
            list-style-type: decimal;
            padding-left: 1.5rem;
            margin-bottom: 0.75rem;
            color: #cbd5e1;
        }
        #aiReportContent ol > li {
            margin-bottom: 0.4rem;
        }
        #aiReportContent strong {
            color: #ffffff;
            font-weight: 700;
        }
        #aiReportContent table {
            width: 100%;
            border-collapse: collapse;
            background-color: rgba(15, 23, 42, 0.75);
            font-size: 0.75rem;
        }
        #aiReportContent th {
            background: linear-gradient(135deg, rgba(16, 185, 129, 0.25), rgba(6, 78, 59, 0.4));
            color: #6ee7b7;
            font-weight: 700;
            text-align: left;
            padding: 0.65rem 0.85rem;
            border-bottom: 1px solid rgba(51, 65, 85, 0.8);
            border-right: 1px solid rgba(51, 65, 85, 0.4);
        }
        #aiReportContent th:last-child {
            border-right: none;
        }
        #aiReportContent td {
            padding: 0.6rem 0.85rem;
            border-bottom: 1px solid rgba(51, 65, 85, 0.4);
            border-right: 1px solid rgba(51, 65, 85, 0.3);
            color: #e2e8f0;
        }
        #aiReportContent td:last-child {
            border-right: none;
        }
        #aiReportContent tr:last-child td {
            border-bottom: none;
        }
        #aiReportContent tr:hover td {
            background-color: rgba(30, 41, 59, 0.6);
        }
        #aiReportContent blockquote {
            margin: 0.75rem 0;
            padding: 0.65rem 1rem;
            background-color: rgba(15, 23, 42, 0.85);
            border-left: 4px solid #10b981;
            border-radius: 0 0.5rem 0.5rem 0;
            color: #94a3b8;
            font-style: italic;
        }
        #aiReportContent code {
            background-color: rgba(30, 41, 59, 0.9);
            color: #34d399;
            padding: 0.15rem 0.35rem;
            border-radius: 0.25rem;
            font-size: 0.75rem;
        }
        .ai-callout-warning {
            background: rgba(245, 158, 11, 0.12);
            border: 1px solid rgba(245, 158, 11, 0.4);
            border-radius: 0.75rem;
            padding: 0.75rem 1rem;
            margin: 0.6rem 0;
            color: #fef3c7;
        }
        .ai-callout-recommend {
            background: rgba(16, 185, 129, 0.12);
            border: 1px solid rgba(16, 185, 129, 0.4);
            border-radius: 0.75rem;
            padding: 0.75rem 1rem;
            margin: 0.6rem 0;
            color: #d1fae5;
        }
    </style>
</head>
<body class="bg-background text-on-surface font-body-md text-body-md flex h-screen overflow-hidden">

<!-- SIDEBAR CHUẨN ĐỒNG BỘ -->
<jsp:include page="/WEB-INF/views/components/admin-sidebar.jsp" />

<!-- Main Content Wrapper -->
<div class="flex-1 flex flex-col h-full overflow-hidden">

    <!-- Header -->
    <header class="h-20 bg-surface-container-lowest border-b border-surface-variant flex items-center justify-between px-6 flex-shrink-0 z-10 shadow-[0px_4px_20px_rgba(0,0,0,0.02)]">
        <div class="flex items-center w-full max-w-md">
            <div class="relative w-full">
                <svg class="w-4 h-4 absolute left-3 top-1/2 -translate-y-1/2 text-outline"><use href="#icon-search"/></svg>
                <input class="w-full pl-10 pr-4 py-2 bg-surface-container rounded-md border-transparent focus:border-primary focus:ring-1 focus:ring-primary font-body-md text-body-md transition-shadow text-xs" placeholder="Tìm kiếm nhanh đơn hàng, sản phẩm..." type="text"/>
            </div>
        </div>
        <div class="flex items-center gap-4 flex-shrink-0">
            <div class="flex items-center gap-3 min-w-0">
                <div class="flex flex-col text-right min-w-0">
                    <span class="font-bold text-xs text-on-surface truncate max-w-[160px]">${sessionScope.USERMODEL.fullName != null ? sessionScope.USERMODEL.fullName : 'Admin'}</span>
                    <span class="text-[10px] text-slate-400">Quản trị viên</span>
                </div>
                <div class="w-9 h-9 rounded-full bg-primary/10 text-primary flex items-center justify-center font-bold flex-shrink-0">
                    <svg class="w-5 h-5"><use href="#icon-customer"/></svg>
                </div>
            </div>
            <a href="${pageContext.request.contextPath}/logout" class="flex items-center gap-1 text-xs text-error hover:underline font-semibold" title="Đăng xuất">
                <svg class="w-4 h-4"><use href="#icon-logout"/></svg>
                <span>Đăng xuất</span>
            </a>
        </div>
    </header>

    <!-- Main Scrollable Area -->
    <main class="flex-1 overflow-y-auto p-6 bg-[#f8fafc] space-y-6">

        <!-- TIÊU ĐỀ & CÁC NÚT THAO TÁC XUẤT -->
        <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-4">
            <div>
                <h1 class="text-2xl font-black text-slate-800">Tổng quan Hoạt động Kinh doanh</h1>
                <p class="text-xs text-slate-500 mt-1">Giám sát doanh thu, biên lợi nhuận, cấu trúc đơn hàng, sản phẩm bán chạy và hiệu suất shipper</p>
            </div>
            <div class="flex items-center gap-3">
                <a href="${pageContext.request.contextPath}/admin/dashboard/export-excel" class="inline-flex items-center gap-1.5 px-3.5 py-2 bg-emerald-600 hover:bg-emerald-700 text-white rounded-xl font-bold text-xs shadow-sm transition-all">
                    <svg class="w-4 h-4 text-white"><use href="#icon-receipt"/></svg>
                    <span>Xuất Excel</span>
                </a>
            </div>
        </div>

        <!-- THANH BỘ LỌC KHOẢNG NGÀY & PHÍM TẮT NHANH (DATE RANGE FILTER) -->
        <div class="bg-white p-4 rounded-2xl border border-slate-200 shadow-sm space-y-3">
            <div class="flex flex-col lg:flex-row lg:items-center justify-between gap-4">
                <div class="flex items-center gap-2">
                    <svg class="w-5 h-5 text-primary"><use href="#icon-calendar"/></svg>
                    <span class="font-bold text-xs text-slate-700 uppercase tracking-wider">Thời gian theo dõi:</span>
                    <span id="activeFilterBadge" class="px-2.5 py-0.5 bg-primary/10 text-primary font-bold text-xs rounded-full">
                        Toàn thời gian (Tổng hợp)
                    </span>
                </div>

                <!-- Form chọn từ ngày - đến ngày -->
                <div class="flex flex-wrap items-center gap-2.5 text-xs">
                    <div class="flex items-center gap-1.5 bg-slate-50 px-2.5 py-1.5 rounded-xl border border-slate-200">
                        <span class="text-slate-400 font-semibold text-[11px]">Từ:</span>
                        <input type="date" id="dashboardStartDate" class="bg-transparent text-xs text-slate-700 outline-none border-none p-0 focus:ring-0">
                    </div>
                    <div class="flex items-center gap-1.5 bg-slate-50 px-2.5 py-1.5 rounded-xl border border-slate-200">
                        <span class="text-slate-400 font-semibold text-[11px]">Đến:</span>
                        <input type="date" id="dashboardEndDate" class="bg-transparent text-xs text-slate-700 outline-none border-none p-0 focus:ring-0">
                    </div>
                    <button type="button" onclick="applyCustomDateRange()" class="px-3.5 py-1.5 bg-primary hover:bg-primary-container text-white font-bold rounded-xl shadow-sm transition-colors flex items-center gap-1">
                        <svg class="w-3.5 h-3.5"><use href="#icon-filter"/></svg> Áp dụng
                    </button>
                    <button type="button" onclick="resetDashboardFilter()" class="px-2.5 py-1.5 bg-slate-100 hover:bg-slate-200 text-slate-600 font-bold rounded-xl transition-colors" title="Đặt lại về mặc định">
                        <svg class="w-3.5 h-3.5"><use href="#icon-refresh"/></svg>
                    </button>
                </div>
            </div>

            <!-- Các nút phím tắt chọn nhanh -->
            <div class="flex items-center gap-2 pt-2 border-t border-slate-100 text-xs flex-wrap">
                <span class="text-slate-400 text-[11px]">Mốc nhanh:</span>
                <button type="button" data-preset="today" onclick="selectQuickPreset('today', 'Hôm nay', this)" class="preset-btn px-2.5 py-1 rounded-lg bg-slate-100 hover:bg-primary/10 hover:text-primary text-slate-600 font-medium text-[11px] transition-colors">Hôm nay</button>
                <button type="button" data-preset="7days" onclick="selectQuickPreset('7days', '7 ngày qua', this)" class="preset-btn px-2.5 py-1 rounded-lg bg-slate-100 hover:bg-primary/10 hover:text-primary text-slate-600 font-medium text-[11px] transition-colors">7 ngày qua</button>
                <button type="button" data-preset="30days" onclick="selectQuickPreset('30days', '30 ngày qua', this)" class="preset-btn px-2.5 py-1 rounded-lg bg-slate-100 hover:bg-primary/10 hover:text-primary text-slate-600 font-medium text-[11px] transition-colors">30 ngày qua</button>
                <button type="button" data-preset="thisMonth" onclick="selectQuickPreset('thisMonth', 'Tháng này', this)" class="preset-btn px-2.5 py-1 rounded-lg bg-slate-100 hover:bg-primary/10 hover:text-primary text-slate-600 font-medium text-[11px] transition-colors">Tháng này</button>
                <button type="button" data-preset="quarter" onclick="selectQuickPreset('quarter', 'Quý này', this)" class="preset-btn px-2.5 py-1 rounded-lg bg-slate-100 hover:bg-primary/10 hover:text-primary text-slate-600 font-medium text-[11px] transition-colors">Quý này</button>
                <button type="button" data-preset="thisYear" onclick="selectQuickPreset('thisYear', 'Năm nay', this)" class="preset-btn px-2.5 py-1 rounded-lg bg-slate-100 hover:bg-primary/10 hover:text-primary text-slate-600 font-medium text-[11px] transition-colors">Năm nay</button>
                <button type="button" data-preset="all" onclick="selectQuickPreset('all', 'Toàn thời gian (Tổng hợp)', this)" class="preset-btn px-2.5 py-1 rounded-lg bg-primary text-white font-bold text-[11px] transition-colors">Toàn thời gian</button>
            </div>
        </div>

        <!-- 4 THẺ KPI TÀI CHÍNH & VẬN HÀNH (ĐỒNG BỘ DỮ LIỆU ĐỘNG) -->
        <div class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-5">
            <!-- Thẻ 1: Doanh thu thuần -->
            <div class="bg-white p-5 rounded-2xl border border-slate-200 shadow-sm hover:shadow-md transition-all">
                <div class="flex items-center justify-between mb-3">
                    <span class="text-xs font-bold text-slate-500 uppercase tracking-wider">Doanh thu thuần</span>
                    <div class="w-10 h-10 rounded-xl bg-lime-50 text-primary flex items-center justify-center">
                        <svg class="w-5 h-5"><use href="#icon-money"/></svg>
                    </div>
                </div>
                <div id="kpiTotalRevenue" class="text-2xl font-black text-primary">
                    <fmt:formatNumber value="${totalRevenue}" type="number" groupingUsed="true"/> ₫
                </div>
                <div class="mt-2 text-xs text-slate-500 flex items-center gap-1.5">
                    <span class="px-1.5 py-0.5 rounded bg-green-100 text-green-700 font-bold text-[11px]">Đã thanh toán</span>
                    <span>Đơn hoàn tất & đã trừ hủy</span>
                </div>
            </div>

            <!-- Thẻ 2: Giá vốn COGS -->
            <div class="bg-white p-5 rounded-2xl border border-slate-200 shadow-sm hover:shadow-md transition-all">
                <div class="flex items-center justify-between mb-3">
                    <span class="text-xs font-bold text-slate-500 uppercase tracking-wider">Giá vốn hàng bán (COGS)</span>
                    <div class="w-10 h-10 rounded-xl bg-amber-50 text-amber-600 flex items-center justify-center">
                        <svg class="w-5 h-5"><use href="#icon-inventory"/></svg>
                    </div>
                </div>
                <div id="kpiTotalCost" class="text-2xl font-black text-amber-600">
                    <fmt:formatNumber value="${totalCost}" type="number" groupingUsed="true"/> ₫
                </div>
                <div class="mt-2 text-xs text-slate-500">
                    Giá vốn bình quân xuất kho
                </div>
            </div>

            <!-- Thẻ 3: Lợi nhuận gộp -->
            <div class="bg-white p-5 rounded-2xl border border-slate-200 shadow-sm hover:shadow-md transition-all">
                <div class="flex items-center justify-between mb-3">
                    <span class="text-xs font-bold text-slate-500 uppercase tracking-wider">Lợi nhuận gộp</span>
                    <div class="w-10 h-10 rounded-xl bg-emerald-50 text-emerald-600 flex items-center justify-center">
                        <svg class="w-5 h-5"><use href="#icon-trend-up"/></svg>
                    </div>
                </div>
                <div id="kpiGrossProfit" class="text-2xl font-black text-emerald-600">
                    <fmt:formatNumber value="${grossProfit}" type="number" groupingUsed="true"/> ₫
                </div>
                <div class="mt-2 text-xs text-slate-500 flex items-center gap-1.5">
                    <span id="kpiProfitMargin" class="px-1.5 py-0.5 rounded bg-emerald-100 text-emerald-800 font-bold text-[11px]">${kpiMetrics.profitMargin}%</span>
                    <span>Biên lợi nhuận gộp</span>
                </div>
            </div>

            <!-- Thẻ 4: Tổng đơn hàng -->
            <div class="bg-white p-5 rounded-2xl border border-slate-200 shadow-sm hover:shadow-md transition-all">
                <div class="flex items-center justify-between mb-3">
                    <span class="text-xs font-bold text-slate-500 uppercase tracking-wider">Tổng đơn hàng</span>
                    <div class="w-10 h-10 rounded-xl bg-blue-50 text-blue-600 flex items-center justify-center">
                        <svg class="w-5 h-5"><use href="#icon-cart"/></svg>
                    </div>
                </div>
                <div id="kpiTotalOrders" class="text-2xl font-black text-slate-800">${totalOrders}</div>
                <div class="mt-2 text-xs text-slate-500 flex items-center gap-1.5">
                    <span id="kpiSuccessRate" class="px-1.5 py-0.5 rounded bg-blue-100 text-blue-700 font-bold text-[11px]">${kpiMetrics.completionRate}%</span>
                    <span>Tỷ lệ giao hàng thành công</span>
                </div>
            </div>
        </div>

        <!-- ================================================================ -->
        <!-- FRUITABLES AI BUSINESS INTELLIGENCE ANALYST (EXECUTIVE COPILOT) -->
        <!-- ================================================================ -->
        <div class="bg-gradient-to-br from-slate-900 via-slate-800 to-indigo-950 rounded-2xl p-6 text-white shadow-xl border border-indigo-900/50 relative overflow-hidden">
            <div class="absolute -right-16 -top-16 w-64 h-64 bg-primary/20 rounded-full blur-3xl pointer-events-none"></div>
            <div class="absolute -left-16 -bottom-16 w-64 h-64 bg-indigo-500/20 rounded-full blur-3xl pointer-events-none"></div>

            <div class="relative z-10 space-y-4">
                <div class="flex flex-col md:flex-row md:items-center justify-between gap-4">
                    <div class="flex items-center gap-3">
                        <div class="w-12 h-12 rounded-2xl bg-gradient-to-br from-primary to-emerald-400 p-0.5 shadow-lg shadow-primary/30 flex items-center justify-center">
                            <div class="w-full h-full bg-slate-900/90 rounded-[14px] flex items-center justify-center">
                                <svg class="w-6 h-6 text-emerald-400"><use href="#icon-ai"/></svg>
                            </div>
                        </div>
                        <div>
                            <div class="flex items-center gap-2">
                                <h2 class="text-lg font-black tracking-tight text-white flex items-center gap-2">
                                    Trợ lí AI
                                </h2>
                                <span class="px-2 py-0.5 rounded-full text-[10px] font-extrabold bg-emerald-500/20 text-emerald-300 border border-emerald-500/30 flex items-center gap-1">
                                    <span class="w-1.5 h-1.5 rounded-full bg-emerald-400 animate-pulse"></span> LLM
                                </span>
                            </div>
                            <p class="text-xs text-slate-300 mt-0.5">Phân tích chuyên sâu doanh thu, biên lợi nhuận, cơ cấu đơn hàng & đề xuất chiến lược phát triển theo thời gian thực</p>
                        </div>
                    </div>

                    <div class="flex items-center gap-2.5 flex-wrap">
                        <button type="button" id="btnGenerateAIReport" onclick="requestAIExecutiveReport(false)" class="px-4 py-2 bg-gradient-to-r from-emerald-500 to-primary hover:from-emerald-600 hover:to-primary-container text-white font-bold text-xs rounded-xl shadow-lg shadow-emerald-900/40 transition-all flex items-center gap-2 active:scale-95">
                            <svg class="w-4 h-4"><use href="#icon-ai"/></svg>
                            <span>Phân tích Doanh số & Chiến lược</span>
                        </button>
                        <button type="button" onclick="requestAIExecutiveReport(true)" class="p-2 bg-slate-800/80 hover:bg-slate-700 text-slate-300 hover:text-white rounded-xl border border-slate-700 transition-colors" title="Bắt buộc làm mới báo cáo">
                            <svg class="w-4 h-4"><use href="#icon-refresh"/></svg>
                        </button>
                    </div>
                </div>

                <!-- Quick Copilot Prompt Chips -->
                <div class="flex items-center gap-2 pt-2 border-t border-slate-700/60 text-xs flex-wrap">
                    <span class="text-slate-400 text-[11px] font-medium flex items-center gap-1">
                        <svg class="w-3.5 h-3.5 text-primary"><use href="#icon-robot"/></svg> Hỏi nhanh Trợ lí AI:
                    </span>
                    <button type="button" onclick="askAICopilot('Đánh giá cơ cấu lợi nhuận gộp và cảnh báo các khoản chi phí giá vốn hiện nay')" class="px-3 py-1 rounded-xl bg-slate-800/80 hover:bg-slate-700 text-slate-200 text-[11px] font-medium border border-slate-700/80 hover:border-emerald-500/50 transition-all">
                        💰 Phân tích biên lợi nhuận & Giá vốn
                    </button>
                    <button type="button" onclick="askAICopilot('Kiểm tra các mặt hàng hoa quả sắp hết kho hoặc ứ đọng và đề xuất kế hoạch nhập xuất hàng')" class="px-3 py-1 rounded-xl bg-slate-800/80 hover:bg-slate-700 text-slate-200 text-[11px] font-medium border border-slate-700/80 hover:border-emerald-500/50 transition-all">
                        ⚠️ Cảnh báo tồn kho hoa quả
                    </button>
                    <button type="button" onclick="askAICopilot('Đề xuất chương trình Flash Sale hoặc gói combo trái cây cuối tuần để tăng doanh thu 20%')" class="px-3 py-1 rounded-xl bg-slate-800/80 hover:bg-slate-700 text-slate-200 text-[11px] font-medium border border-slate-700/80 hover:border-emerald-500/50 transition-all">
                        🚀 Chiến dịch kích cầu cuối tuần
                    </button>
                    <button type="button" onclick="askAICopilot('Đánh giá tỷ lệ giao hàng thành công và cách tối ưu điều phối shipper nội bộ')" class="px-3 py-1 rounded-xl bg-slate-800/80 hover:bg-slate-700 text-slate-200 text-[11px] font-medium border border-slate-700/80 hover:border-emerald-500/50 transition-all">
                        🛵 Tối ưu hiệu suất Shipper
                    </button>
                </div>

                <!-- Custom Admin Query Input -->
                <div class="flex items-center gap-2 pt-1">
                    <div class="relative flex-1">
                        <input type="text" id="adminAICustomQuery" placeholder="Nhập câu hỏi phân tích kinh doanh cụ thể cho Trợ lí AI (VD: Tại sao tỷ lệ hủy đơn cao, nên nhập thêm loại nho nào?...)"
                               class="w-full bg-slate-950/60 border border-slate-700/80 rounded-xl px-4 py-2.5 text-xs text-white placeholder-slate-400 focus:outline-none focus:border-emerald-500 transition-colors"
                               onkeydown="if(event.key==='Enter') submitCustomAIQuery()">
                    </div>
                    <button type="button" onclick="submitCustomAIQuery()" class="px-4 py-2.5 bg-slate-800 hover:bg-slate-700 text-emerald-400 font-bold text-xs rounded-xl border border-slate-700 flex items-center gap-1.5 transition-colors">
                        <svg class="w-3.5 h-3.5"><use href="#icon-send"/></svg> Gửi
                    </button>
                </div>

                <!-- AI Analysis Result Panel -->
                <div id="aiReportCard" class="hidden bg-slate-950/70 rounded-xl p-5 border border-indigo-900/60 space-y-3 transition-all">
                    <div class="flex items-center justify-between pb-2 border-b border-slate-800">
                        <div class="flex items-center gap-2 text-xs">
                            <span class="font-bold text-emerald-400 flex items-center gap-1.5">
                                <svg class="w-4 h-4"><use href="#icon-chart-bar"/></svg>
                                Báo cáo Phân tích Chiến lược Điều hành
                            </span>
                            <span id="aiReportUpdatedTime" class="text-[10px] text-slate-400"></span>
                        </div>
                        <div class="flex items-center gap-2">
                            <button type="button" onclick="copyAIReport()" class="text-slate-400 hover:text-white p-1 rounded-lg hover:bg-slate-800 transition-colors" title="Sao chép báo cáo">
                                <svg class="w-4 h-4"><use href="#icon-receipt"/></svg>
                            </button>
                            <button type="button" onclick="document.getElementById('aiReportCard').classList.add('hidden')" class="text-slate-400 hover:text-white p-1 rounded-lg hover:bg-slate-800 transition-colors" title="Thu gọn">
                                <svg class="w-4 h-4"><use href="#icon-close"/></svg>
                            </button>
                        </div>
                    </div>

                    <!-- Content Area -->
                    <div id="aiReportContent" class="text-xs text-slate-200 leading-relaxed space-y-2 max-h-96 overflow-y-auto pr-2">
                        <!-- Rendered AI Markdown -->
                    </div>
                </div>
            </div>
        </div>

        <!-- ================================================================ -->
        <!-- HỆ THỐNG 8 BIỂU ĐỒ CHUYÊN BIỆT (PHÂN LOẠI CỘT, TRÒN, NGANG)    -->
        <!-- ================================================================ -->

        <!-- HÀNG 1: BIỂU ĐỒ CỘT KÉP (DOANH THU & LỢI NHUẬN) + BIỂU ĐỒ TRÒN (CƠ CẤU THANH TOÁN) -->
        <div class="grid grid-cols-1 lg:grid-cols-12 gap-6">
            <!-- Biểu đồ 1: Cột kép Doanh thu & Lợi nhuận gộp (Grouped Bar Chart) -->
            <div class="lg:col-span-8 chart-card flex flex-col">
                <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-3 mb-3">
                    <div>
                        <h3 class="font-bold text-slate-800 text-sm flex items-center gap-2">
                            <svg class="w-4 h-4 text-primary"><use href="#icon-chart-bar"/></svg>
                            Biểu đồ 1: Doanh thu thuần, Giá vốn & Lợi nhuận gộp
                        </h3>
                        <p class="text-[11px] text-slate-400 mt-0.5">Biểu diễn cột song song Doanh thu (Xanh lá), Lợi nhuận (Xanh ngọc) và đường Giá vốn COGS (Cam)</p>
                    </div>
                    <div class="flex flex-wrap items-center gap-1.5">
                        <!-- Bộ lọc Từ ngày - Đến ngày riêng cho Biểu đồ 1 -->
                        <div class="flex items-center gap-1 bg-slate-50 px-2 py-1 rounded-lg border border-slate-200 text-xs">
                            <span class="text-[10px] text-slate-400 font-semibold">Từ:</span>
                            <input type="date" id="chart1StartDate" class="bg-transparent text-[11px] text-slate-700 outline-none border-none p-0 focus:ring-0">
                        </div>
                        <div class="flex items-center gap-1 bg-slate-50 px-2 py-1 rounded-lg border border-slate-200 text-xs">
                            <span class="text-[10px] text-slate-400 font-semibold">Đến:</span>
                            <input type="date" id="chart1EndDate" class="bg-transparent text-[11px] text-slate-700 outline-none border-none p-0 focus:ring-0">
                        </div>
                        <select id="chart1MetricMode" onchange="updateChart1MetricView()" class="border border-slate-200 rounded-lg px-2 py-1 text-[11px] text-slate-700 outline-none focus:border-primary bg-slate-50 font-medium">
                            <option value="all" selected>Đầy đủ (DT + LN + COGS)</option>
                            <option value="rev_profit">Doanh thu & Lợi nhuận</option>
                            <option value="rev_cost">Doanh thu & Giá vốn</option>
                        </select>
                        <select id="revenueGroupingFilter" onchange="changeRevenueGrouping(this.value)" class="border border-slate-200 rounded-lg px-2 py-1 text-[11px] text-slate-700 outline-none focus:border-primary bg-slate-50 font-medium">
                            <option value="day">Theo ngày</option>
                            <option value="week">Theo tuần</option>
                            <option value="month" selected>Theo tháng</option>
                            <option value="quarter">Theo quý</option>
                        </select>
                        <button type="button" onclick="queryChart1DateRange()" class="px-2.5 py-1 bg-primary hover:bg-primary-container text-white text-[11px] font-bold rounded-lg shadow-sm transition-colors flex items-center gap-1" title="Tra cứu doanh thu theo khoảng ngày">
                            <svg class="w-3.5 h-3.5"><use href="#icon-search"/></svg> Lọc
                        </button>
                        <button type="button" onclick="resetChart1DateRange()" class="p-1 bg-slate-100 hover:bg-slate-200 text-slate-600 rounded-lg transition-colors" title="Đặt lại mốc thời gian">
                            <svg class="w-3.5 h-3.5"><use href="#icon-refresh"/></svg>
                        </button>
                    </div>
                </div>
                <div id="chart1SummaryStrip" class="grid grid-cols-2 sm:grid-cols-4 gap-2 mb-3 text-[11px]"></div>
                <div class="relative flex-1 min-h-[300px] w-full">
                    <canvas id="revenueBarChart"></canvas>
                </div>
            </div>

            <!-- Biểu đồ 2: Cơ cấu Doanh thu theo Phương thức thanh toán (Doughnut Chart) -->
            <div class="lg:col-span-4 chart-card flex flex-col justify-between">
                <div class="space-y-2.5 mb-3">
                    <div class="flex items-start justify-between gap-2">
                        <div>
                            <h3 class="font-bold text-slate-800 text-sm flex items-center gap-2">
                                <svg class="w-4 h-4 text-amber-500"><use href="#icon-category"/></svg>
                                Biểu đồ 2: Cơ cấu Phương thức Thanh toán
                            </h3>
                            <p class="text-[11px] text-slate-400 mt-0.5">Đầy đủ 3 kênh: Tiền mặt COD, VNPay QR & Ví MoMo</p>
                        </div>
                    </div>
                    <!-- Bộ truy vấn riêng cho Biểu đồ 2 -->
                    <div class="flex flex-wrap items-center gap-1.5 pt-1 border-t border-slate-100">
                        <select id="chart2PeriodFilter" onchange="onChartPeriodChange(2, this.value)" class="per-chart-period border border-slate-200 rounded-lg px-2 py-1 text-[11px] text-slate-700 outline-none focus:border-primary bg-slate-50 font-medium">
                            <option value="all" selected>Kỳ: Toàn thời gian</option>
                            <option value="today">Kỳ: Hôm nay</option>
                            <option value="7days">Kỳ: 7 ngày qua</option>
                            <option value="30days">Kỳ: 30 ngày qua</option>
                            <option value="thisMonth">Kỳ: Tháng này</option>
                            <option value="quarter">Kỳ: Quý này</option>
                            <option value="thisYear">Kỳ: Năm nay</option>
                            <option value="custom">Tùy chỉnh ngày...</option>
                        </select>
                        <select id="chart2MetricFilter" onchange="renderChart2_PaymentMethod(lastChart2Data)" class="border border-slate-200 rounded-lg px-2 py-1 text-[11px] text-slate-700 outline-none focus:border-primary bg-slate-50 font-medium">
                            <option value="amount" selected>Theo Doanh thu (₫)</option>
                            <option value="count">Theo Số đơn hàng</option>
                        </select>
                    </div>
                    <div id="chart2CustomDates" class="hidden flex-wrap items-center gap-1.5 bg-slate-50 p-1.5 rounded-lg border border-slate-200 text-[11px]">
                        <input type="date" id="chart2StartDate" class="bg-white border border-slate-200 rounded px-1.5 py-0.5 text-[11px] text-slate-700">
                        <span class="text-slate-400">&rarr;</span>
                        <input type="date" id="chart2EndDate" class="bg-white border border-slate-200 rounded px-1.5 py-0.5 text-[11px] text-slate-700">
                        <button type="button" onclick="queryChart2Data()" class="px-2 py-0.5 bg-primary text-white font-bold rounded">Lọc</button>
                    </div>
                </div>
                <div class="relative h-[210px] w-full flex items-center justify-center">
                    <canvas id="paymentMethodChart"></canvas>
                </div>
                <div id="paymentMethodLegend" class="mt-3 space-y-1.5 text-xs">
                    <!-- Dynamic Legend JS -->
                </div>
            </div>
        </div>

        <!-- HÀNG 2: BIỂU ĐỒ TRÒN (TRẠNG THÁI ĐƠN) + BIỂU ĐỒ CỘT NGANG (TOP SẢN PHẨM BÁN CHẠY) -->
        <div class="grid grid-cols-1 lg:grid-cols-12 gap-6">
            <!-- Biểu đồ 3: Phân bổ Trạng thái Đơn hàng (Doughnut Chart) -->
            <div class="lg:col-span-5 chart-card flex flex-col justify-between">
                <div class="space-y-2.5 mb-3">
                    <div>
                        <h3 class="font-bold text-slate-800 text-sm flex items-center gap-2">
                            <svg class="w-4 h-4 text-blue-500"><use href="#icon-category"/></svg>
                            Biểu đồ 3: Phân bổ Trạng thái Đơn hàng
                        </h3>
                        <p class="text-[11px] text-slate-400 mt-0.5">Thống kê số lượng đơn, tổng giá trị và tỷ trọng theo từng trạng thái</p>
                    </div>
                    <!-- Bộ truy vấn riêng cho Biểu đồ 3 -->
                    <div class="flex flex-wrap items-center gap-1.5 pt-1 border-t border-slate-100">
                        <select id="chart3PeriodFilter" onchange="onChartPeriodChange(3, this.value)" class="per-chart-period border border-slate-200 rounded-lg px-2 py-1 text-[11px] text-slate-700 outline-none focus:border-primary bg-slate-50 font-medium">
                            <option value="all" selected>Kỳ: Toàn thời gian</option>
                            <option value="today">Kỳ: Hôm nay</option>
                            <option value="7days">Kỳ: 7 ngày qua</option>
                            <option value="30days">Kỳ: 30 ngày qua</option>
                            <option value="thisMonth">Kỳ: Tháng này</option>
                            <option value="quarter">Kỳ: Quý này</option>
                            <option value="thisYear">Kỳ: Năm nay</option>
                            <option value="custom">Tùy chỉnh ngày...</option>
                        </select>
                        <select id="chart3ModeFilter" onchange="renderChart3_OrderStatus(lastChart3Data)" class="border border-slate-200 rounded-lg px-2 py-1 text-[11px] text-slate-700 outline-none focus:border-primary bg-slate-50 font-medium">
                            <option value="group" selected>4 Nhóm tổng hợp</option>
                            <option value="detail">Chi tiết 7 trạng thái</option>
                        </select>
                        <select id="chart3MetricFilter" onchange="renderChart3_OrderStatus(lastChart3Data)" class="border border-slate-200 rounded-lg px-2 py-1 text-[11px] text-slate-700 outline-none focus:border-primary bg-slate-50 font-medium">
                            <option value="count" selected>Theo Số đơn</option>
                            <option value="amount">Theo Giá trị (₫)</option>
                        </select>
                    </div>
                    <div id="chart3CustomDates" class="hidden flex-wrap items-center gap-1.5 bg-slate-50 p-1.5 rounded-lg border border-slate-200 text-[11px]">
                        <input type="date" id="chart3StartDate" class="bg-white border border-slate-200 rounded px-1.5 py-0.5 text-[11px] text-slate-700">
                        <span class="text-slate-400">&rarr;</span>
                        <input type="date" id="chart3EndDate" class="bg-white border border-slate-200 rounded px-1.5 py-0.5 text-[11px] text-slate-700">
                        <button type="button" onclick="queryChart3Data()" class="px-2 py-0.5 bg-primary text-white font-bold rounded">Lọc</button>
                    </div>
                </div>
                <div class="relative h-[210px] w-full flex items-center justify-center">
                    <canvas id="orderStatusChart"></canvas>
                </div>
                <div id="orderStatusLegend" class="mt-3 space-y-1.5 text-xs max-h-[210px] overflow-y-auto pr-1">
                    <!-- Dynamic Legend JS -->
                </div>
            </div>

            <!-- Biểu đồ 4: Top Sản phẩm Bán chạy nhất (Horizontal Bar Chart) -->
            <div class="lg:col-span-7 chart-card flex flex-col">
                <div class="space-y-2.5 mb-3">
                    <div>
                        <h3 class="font-bold text-slate-800 text-sm flex items-center gap-2">
                            <svg class="w-4 h-4 text-emerald-600"><use href="#icon-trend-up"/></svg>
                            Biểu đồ 4: Top Sản phẩm Hoa quả Bán chạy nhất
                        </h3>
                        <p class="text-[11px] text-slate-400 mt-0.5">Xếp hạng theo sản lượng đã bán, doanh thu đóng góp và số đơn hàng</p>
                    </div>
                    <!-- Bộ truy vấn riêng cho Biểu đồ 4 -->
                    <div class="flex flex-wrap items-center gap-2 pt-2 border-t border-slate-100">
                        <select id="chart4PeriodFilter" onchange="onChartPeriodChange(4, this.value)" class="per-chart-period border border-slate-200 rounded-lg py-1 text-[11px] text-slate-700 outline-none focus:border-primary bg-slate-50 font-medium">
                            <option value="all" selected>Kỳ: Toàn thời gian</option>
                            <option value="today">Kỳ: Hôm nay</option>
                            <option value="7days">Kỳ: 7 ngày qua</option>
                            <option value="30days">Kỳ: 30 ngày qua</option>
                            <option value="thisMonth">Kỳ: Tháng này</option>
                            <option value="quarter">Kỳ: Quý này</option>
                            <option value="thisYear">Kỳ: Năm nay</option>
                            <option value="custom">Tùy chỉnh ngày...</option>
                        </select>
                        <select id="chart4LimitFilter" onchange="queryChart4Data()" class="border border-slate-200 rounded-lg py-1 text-[11px] text-slate-700 outline-none focus:border-primary bg-slate-50 font-medium">
                            <option value="5" selected>Top 5 SP</option>
                            <option value="8">Top 8 SP</option>
                            <option value="10">Top 10 SP</option>
                        </select>
                        <select id="chart4MetricFilter" onchange="renderChart4_TopProducts(lastChart4Data)" class="border border-slate-200 rounded-lg py-1 text-[11px] text-slate-700 outline-none focus:border-primary bg-slate-50 font-medium">
                            <option value="quantity" selected>Theo Sản lượng (Kg/Hộp)</option>
                            <option value="revenue">Theo Doanh thu (₫)</option>
                            <option value="orders">Theo Số đơn hàng</option>
                        </select>
                    </div>
                    <div id="chart4CustomDates" class="hidden flex-wrap items-center gap-1.5 bg-slate-50 p-1.5 rounded-lg border border-slate-200 text-[11px]">
                        <input type="date" id="chart4StartDate" class="bg-white border border-slate-200 rounded px-1.5 py-0.5 text-[11px] text-slate-700">
                        <span class="text-slate-400">&rarr;</span>
                        <input type="date" id="chart4EndDate" class="bg-white border border-slate-200 rounded px-1.5 py-0.5 text-[11px] text-slate-700">
                        <button type="button" onclick="queryChart4Data()" class="px-2 py-0.5 bg-primary text-white font-bold rounded">Lọc</button>
                    </div>
                </div>
                <div id="chart4SummaryStrip" class="grid grid-cols-1 sm:grid-cols-3 gap-2 mb-3 text-[11px]"></div>
                <div class="relative flex-1 min-h-[300px] w-full">
                    <canvas id="topProductsChart"></canvas>
                </div>
            </div>
        </div>

        <!-- HÀNG 3: BIỂU ĐỒ DANH MỤC & TỒN KHO + BIỂU ĐỒ DIỆN TÍCH (XU HƯỚNG ĐƠN HÀNG) -->
        <div class="grid grid-cols-1 lg:grid-cols-12 gap-6">
            <!-- Biểu đồ 5: Cơ cấu Danh mục Sản phẩm (Doughnut / Bar Chart) -->
            <div class="lg:col-span-6 chart-card flex flex-col justify-between">
                <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-2 mb-4">
                    <div>
                        <h3 class="font-bold text-slate-800 text-sm flex items-center gap-2">
                            <svg class="w-4 h-4 text-purple-600"><use href="#icon-category"/></svg>
                            Biểu đồ 5: Cơ cấu Danh mục & Tồn kho Sản phẩm
                        </h3>
                        <p class="text-[11px] text-slate-400 mt-0.5">Thống kê Tổng SKU, Đang còn hàng & Hết hàng theo từng danh mục</p>
                    </div>
                    <div class="flex flex-wrap items-center gap-1.5">
                        <select id="chart5MetricFilter" onchange="renderChart5_Category(lastChart5Data)" class="border border-slate-200 rounded-lg px-2 py-1 text-[11px] text-slate-700 outline-none focus:border-primary bg-slate-50 font-medium">
                            <option value="total" selected>Tổng số SKU</option>
                            <option value="inStock">Đang còn hàng</option>
                            <option value="outOfStock">Đang hết hàng</option>
                        </select>
                        <select id="categorySelectFilter" class="border border-slate-200 rounded-lg px-2 py-1 text-[11px] text-slate-700 outline-none max-w-[125px] truncate bg-slate-50">
                            <c:forEach var="cat" items="${categoryDistribution.categories}">
                                <option value="${cat.id}">${cat.name}</option>
                            </c:forEach>
                        </select>
                        <button type="button" onclick="openCategoryDrilldown()" class="px-2.5 py-1 bg-primary text-white text-[11px] font-bold rounded-lg hover:bg-primary-container transition-colors flex items-center gap-1 shadow-sm">
                            <svg class="w-3.5 h-3.5"><use href="#icon-eye"/></svg> Xem
                        </button>
                    </div>
                </div>
                <div class="grid grid-cols-1 sm:grid-cols-12 gap-3 items-center">
                    <div class="sm:col-span-6 relative h-[250px] w-full flex items-center justify-center">
                        <canvas id="categoryChart"></canvas>
                    </div>
                    <div class="sm:col-span-6 space-y-1.5 max-h-[250px] overflow-y-auto pr-1 text-xs" id="categoryDoughnutLegend">
                        <!-- Legend màu sắc từng danh mục sẽ được tạo tự động bởi JavaScript -->
                    </div>
                </div>
            </div>

            <!-- Biểu đồ 6: Xu hướng Số lượng Đơn hàng theo Thời gian (Area Spline Chart) -->
            <div class="lg:col-span-6 chart-card flex flex-col">
                <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-3 mb-4">
                    <div>
                        <h3 class="font-bold text-slate-800 text-sm flex items-center gap-2">
                            <svg class="w-4 h-4 text-sky-600"><use href="#icon-trend-up"/></svg>
                            Biểu đồ 6: Xu hướng Phát sinh Đơn hàng theo Thời gian
                        </h3>
                        <p class="text-[11px] text-slate-400 mt-0.5">Thống kê Tổng đơn, Giao thành công, Đang xử lý/giao và Thất bại/Hủy</p>
                    </div>
                    <div class="flex flex-wrap items-center gap-1.5">
                        <!-- Bộ lọc Từ ngày - Đến ngày riêng cho Biểu đồ 6 -->
                        <div class="flex items-center gap-1 bg-slate-50 px-2 py-1 rounded-lg border border-slate-200 text-xs">
                            <span class="text-[10px] text-slate-400 font-semibold">Từ:</span>
                            <input type="date" id="chart6StartDate" class="bg-transparent text-[11px] text-slate-700 outline-none border-none p-0 focus:ring-0">
                        </div>
                        <div class="flex items-center gap-1 bg-slate-50 px-2 py-1 rounded-lg border border-slate-200 text-xs">
                            <span class="text-[10px] text-slate-400 font-semibold">Đến:</span>
                            <input type="date" id="chart6EndDate" class="bg-transparent text-[11px] text-slate-700 outline-none border-none p-0 focus:ring-0">
                        </div>
                        <select id="orderTrendsGroupingFilter" onchange="changeOrderTrendsGrouping(this.value)" class="border border-slate-200 rounded-lg px-2 py-1 text-[11px] text-slate-700 outline-none focus:border-primary bg-slate-50 font-medium">
                            <option value="day">Theo ngày</option>
                            <option value="week">Theo tuần</option>
                            <option value="month" selected>Theo tháng</option>
                            <option value="quarter">Theo quý</option>
                        </select>
                        <button type="button" onclick="queryChart6DateRange()" class="px-2.5 py-1 bg-primary hover:bg-primary-container text-white text-[11px] font-bold rounded-lg shadow-sm transition-colors flex items-center gap-1" title="Tra cứu xu hướng đơn hàng theo khoảng ngày">
                            <svg class="w-3.5 h-3.5"><use href="#icon-search"/></svg> Lọc
                        </button>
                        <button type="button" onclick="resetChart6DateRange()" class="p-1 bg-slate-100 hover:bg-slate-200 text-slate-600 rounded-lg transition-colors" title="Đặt lại mốc thời gian">
                            <svg class="w-3.5 h-3.5"><use href="#icon-refresh"/></svg>
                        </button>
                    </div>
                </div>
                <div class="relative flex-1 min-h-[270px] w-full">
                    <canvas id="orderTrendsChart"></canvas>
                </div>
            </div>
        </div>

        <!-- HÀNG 4: BIỂU ĐỒ CỘT (HIỆU SUẤT SHIPPER) + BIỂU ĐỒ TRÒN (KHUNG GIỜ GIAO HÀNG) -->
        <div class="grid grid-cols-1 lg:grid-cols-12 gap-6">
            <!-- Biểu đồ 7: Hiệu suất Vận chuyển của Đội ngũ Shipper (Grouped Bar Chart) -->
            <div class="lg:col-span-7 chart-card flex flex-col">
                <div class="space-y-2.5 mb-3">
                    <div class="flex items-center justify-between gap-2">
                        <div>
                            <h3 class="font-bold text-slate-800 text-sm flex items-center gap-2">
                                <svg class="w-4 h-4 text-indigo-600"><use href="#icon-shipper"/></svg>
                                Biểu đồ 7: Hiệu suất Giao hàng của Đội ngũ Shipper
                            </h3>
                            <p class="text-[11px] text-slate-400 mt-0.5">Đối sánh Đơn giao thành công, Đang giao, Giao thất bại & Tỷ lệ hoàn thành</p>
                        </div>
                        <a href="${pageContext.request.contextPath}/admin/delivery-failures" class="text-[11px] text-primary hover:underline font-bold flex items-center gap-0.5 flex-shrink-0">
                            Đối soát &rarr;
                        </a>
                    </div>
                    <div class="flex flex-wrap items-center gap-2 pt-2 border-t border-slate-100">
                        <select id="chart7PeriodFilter" onchange="onChartPeriodChange(7, this.value)" class="per-chart-period border border-slate-200 rounded-lg py-1 text-[11px] text-slate-700 outline-none focus:border-primary bg-slate-50 font-medium">
                            <option value="all" selected>Kỳ: Toàn thời gian</option>
                            <option value="today">Kỳ: Hôm nay</option>
                            <option value="7days">Kỳ: 7 ngày qua</option>
                            <option value="30days">Kỳ: 30 ngày qua</option>
                            <option value="thisMonth">Kỳ: Tháng này</option>
                            <option value="quarter">Kỳ: Quý này</option>
                            <option value="thisYear">Kỳ: Năm nay</option>
                            <option value="custom">Tùy chỉnh ngày...</option>
                        </select>
                        <select id="chart7MetricFilter" onchange="renderChart7_Shipper(lastChart7Data)" class="border border-slate-200 rounded-lg py-1 text-[11px] text-slate-700 outline-none focus:border-primary bg-slate-50 font-medium">
                            <option value="counts" selected>Số đơn (Thành công / Đang giao / Lỗi)</option>
                            <option value="rate">Tỷ lệ giao thành công (%)</option>
                        </select>
                    </div>
                </div>
                <div id="chart7CustomDates" class="hidden flex-wrap items-center gap-1.5 bg-slate-50 p-1.5 mb-2 rounded-lg border border-slate-200 text-[11px]">
                    <input type="date" id="chart7StartDate" class="bg-white border border-slate-200 rounded px-1.5 py-0.5 text-[11px] text-slate-700">
                    <span class="text-slate-400">&rarr;</span>
                    <input type="date" id="chart7EndDate" class="bg-white border border-slate-200 rounded px-1.5 py-0.5 text-[11px] text-slate-700">
                    <button type="button" onclick="queryChart7Data()" class="px-2 py-0.5 bg-primary text-white font-bold rounded">Lọc</button>
                </div>
                <div class="relative flex-1 min-h-[280px] w-full">
                    <canvas id="shipperPerformanceChart"></canvas>
                </div>
            </div>

            <!-- Biểu đồ 8: Phân bổ Đơn hàng theo Khung giờ giao (Doughnut / Polar Chart) -->
            <div class="lg:col-span-5 chart-card flex flex-col justify-between">
                <div class="space-y-2.5 mb-3">
                    <div>
                        <h3 class="font-bold text-slate-800 text-sm flex items-center gap-2">
                            <svg class="w-4 h-4 text-teal-600"><use href="#icon-calendar"/></svg>
                            Biểu đồ 8: Tỷ trọng Khung giờ Giao hàng
                        </h3>
                        <p class="text-[11px] text-slate-400 mt-0.5">Đầy đủ 4 khung giờ: Hỏa tốc 1-2h, Buổi Sáng, Buổi Chiều, Buổi Tối</p>
                    </div>
                    <div class="flex flex-wrap items-center gap-1.5 pt-1 border-t border-slate-100">
                        <select id="chart8PeriodFilter" onchange="onChartPeriodChange(8, this.value)" class="per-chart-period border border-slate-200 rounded-lg px-2 py-1 text-[11px] text-slate-700 outline-none focus:border-primary bg-slate-50 font-medium">
                            <option value="all" selected>Kỳ: Toàn thời gian</option>
                            <option value="today">Kỳ: Hôm nay</option>
                            <option value="7days">Kỳ: 7 ngày qua</option>
                            <option value="30days">Kỳ: 30 ngày qua</option>
                            <option value="thisMonth">Kỳ: Tháng này</option>
                            <option value="quarter">Kỳ: Quý này</option>
                            <option value="thisYear">Kỳ: Năm nay</option>
                            <option value="custom">Tùy chỉnh ngày...</option>
                        </select>
                        <select id="chart8MetricFilter" onchange="renderChart8_DeliverySlots(lastChart8Data)" class="border border-slate-200 rounded-lg px-2 py-1 text-[11px] text-slate-700 outline-none focus:border-primary bg-slate-50 font-medium">
                            <option value="count" selected>Theo Số đơn hàng</option>
                            <option value="amount">Theo Doanh thu (₫)</option>
                        </select>
                    </div>
                    <div id="chart8CustomDates" class="hidden flex-wrap items-center gap-1.5 bg-slate-50 p-1.5 rounded-lg border border-slate-200 text-[11px]">
                        <input type="date" id="chart8StartDate" class="bg-white border border-slate-200 rounded px-1.5 py-0.5 text-[11px] text-slate-700">
                        <span class="text-slate-400">&rarr;</span>
                        <input type="date" id="chart8EndDate" class="bg-white border border-slate-200 rounded px-1.5 py-0.5 text-[11px] text-slate-700">
                        <button type="button" onclick="queryChart8Data()" class="px-2 py-0.5 bg-primary text-white font-bold rounded">Lọc</button>
                    </div>
                </div>
                <div class="relative h-[210px] w-full flex items-center justify-center">
                    <canvas id="deliverySlotChart"></canvas>
                </div>
                <div id="deliverySlotLegend" class="mt-3 space-y-1.5 text-xs">
                    <!-- Dynamic Legend JS -->
                </div>
            </div>
        </div>

        <!-- ================================================================ -->
        <!-- HÀNG 5: THỐNG KÊ KHÁCH HÀNG, ĐĂNG KÝ & TƯƠNG TÁC SỬ DỤNG WEB   -->
        <!-- ================================================================ -->
        <div class="mt-8 pt-6 border-t border-slate-200/80 space-y-6">
            <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-3">
                <div>
                    <h2 class="text-lg font-black text-slate-800 flex items-center gap-2">
                        <svg class="w-5 h-5 text-primary"><use href="#icon-customer"/></svg>
                        <span>Thống kê Khách hàng & Mức độ Sử dụng Web</span>
                    </h2>
                    <p class="text-xs text-slate-400 mt-0.5">Giám sát lượng khách hàng đăng ký mới, phương thức đăng nhập và tỷ lệ khách hàng mua sắm trên hệ thống</p>
                </div>
                <div class="flex items-center gap-2">
                    <a href="${pageContext.request.contextPath}/admin/customers" class="px-3.5 py-1.5 bg-white border border-slate-200 hover:border-primary hover:text-primary text-slate-700 text-xs font-bold rounded-xl transition-all flex items-center gap-1.5 shadow-sm">
                        <svg class="w-4 h-4 text-primary"><use href="#icon-customer"/></svg>
                        <span>Chi tiết Khách hàng &rarr;</span>
                    </a>
                </div>
            </div>

            <!-- 4 Thẻ KPI Khách hàng & Sử dụng web -->
            <div class="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-4">
                <!-- KPI 1: Tổng khách hàng -->
                <div class="bg-white p-4 rounded-2xl border border-slate-200 shadow-sm flex items-center justify-between">
                    <div>
                        <span class="text-[11px] font-bold text-slate-400 uppercase tracking-wider">Tổng khách hàng</span>
                        <div id="kpiCustomerTotal" class="text-2xl font-black text-slate-800 mt-0.5">
                            ${customerEngagement.totalCustomers != null ? customerEngagement.totalCustomers : 0}
                        </div>
                        <div class="text-[11px] text-emerald-600 font-semibold mt-0.5 flex items-center gap-0.5">
                            <svg class="w-3 h-3 text-emerald-600"><use href="#icon-check"/></svg>
                            <span>Đang hoạt động: <strong id="kpiCustomerActive">${customerEngagement.activeCount != null ? customerEngagement.activeCount : 0}</strong></span>
                        </div>
                    </div>
                    <div class="w-11 h-11 rounded-2xl bg-emerald-50 text-emerald-600 flex items-center justify-center flex-shrink-0">
                        <svg class="w-5 h-5"><use href="#icon-customer"/></svg>
                    </div>
                </div>

                <!-- KPI 2: Khách hàng mua sắm -->
                <div class="bg-white p-4 rounded-2xl border border-slate-200 shadow-sm flex items-center justify-between">
                    <div>
                        <span class="text-[11px] font-bold text-slate-400 uppercase tracking-wider">Khách mua hàng</span>
                        <div id="kpiActiveBuyers" class="text-2xl font-black text-blue-600 mt-0.5">
                            ${customerEngagement.totalBuyers != null ? customerEngagement.totalBuyers : 0}
                        </div>
                        <div class="text-[11px] text-blue-600 font-semibold mt-0.5 flex items-center gap-0.5">
                            <svg class="w-3 h-3 text-blue-600"><use href="#icon-cart"/></svg>
                            <span>Tỷ lệ mua: <strong id="kpiConversionRate">${customerEngagement.conversionRate != null ? customerEngagement.conversionRate : 0}%</strong></span>
                        </div>
                    </div>
                    <div class="w-11 h-11 rounded-2xl bg-blue-50 text-blue-600 flex items-center justify-center flex-shrink-0">
                        <svg class="w-5 h-5"><use href="#icon-order"/></svg>
                    </div>
                </div>

                <!-- KPI 3: Khách hàng thân thiết quay lại -->
                <div class="bg-white p-4 rounded-2xl border border-slate-200 shadow-sm flex items-center justify-between">
                    <div>
                        <span class="text-[11px] font-bold text-slate-400 uppercase tracking-wider">Khách mua lại (>= 2 đơn)</span>
                        <div id="kpiLoyalBuyers" class="text-2xl font-black text-purple-600 mt-0.5">
                            ${customerEngagement.loyalBuyers != null ? customerEngagement.loyalBuyers : 0}
                        </div>
                        <div class="text-[11px] text-purple-600 font-semibold mt-0.5 flex items-center gap-0.5">
                            <svg class="w-3 h-3 text-purple-600"><use href="#icon-refresh"/></svg>
                            <span>Tỷ lệ quay lại: <strong id="kpiRetentionRate">${customerEngagement.retentionRate != null ? customerEngagement.retentionRate : 0}%</strong></span>
                        </div>
                    </div>
                    <div class="w-11 h-11 rounded-2xl bg-purple-50 text-purple-600 flex items-center justify-center flex-shrink-0">
                        <svg class="w-5 h-5"><use href="#icon-coupon"/></svg>
                    </div>
                </div>

                <!-- KPI 4: Điểm Loyalty VIP -->
                <div class="bg-white p-4 rounded-2xl border border-slate-200 shadow-sm flex items-center justify-between">
                    <div>
                        <span class="text-[11px] font-bold text-slate-400 uppercase tracking-wider">Điểm thưởng VIP lưu hành</span>
                        <div id="kpiTotalCustomerPoints" class="text-2xl font-black text-amber-600 mt-0.5">
                            <fmt:formatNumber value="${customerEngagement.totalPoints != null ? customerEngagement.totalPoints : 0}" type="number"/> pts
                        </div>
                        <div class="text-[11px] text-amber-700 font-semibold mt-0.5 flex items-center gap-0.5">
                            <svg class="w-3 h-3 text-amber-600"><use href="#icon-claim"/></svg>
                            <span>Đăng ký Google: <strong id="kpiGoogleUsers">${customerEngagement.googleCount != null ? customerEngagement.googleCount : 0}</strong></span>
                        </div>
                    </div>
                    <div class="w-11 h-11 rounded-2xl bg-amber-50 text-amber-600 flex items-center justify-center flex-shrink-0">
                        <svg class="w-5 h-5"><use href="#icon-ai"/></svg>
                    </div>
                </div>
            </div>

            <!-- Biểu đồ 9: Phân khúc Khách hàng & Mức độ Sử dụng Web (Doughnut Chart) -->
            <div class="chart-card">
                <div class="flex flex-col sm:flex-row sm:items-center justify-between gap-3 mb-4 pb-4 border-b border-slate-100">
                    <div>
                        <h3 class="font-bold text-slate-800 text-sm sm:text-base flex items-center gap-2">
                            <svg class="w-5 h-5 text-purple-600"><use href="#icon-category"/></svg>
                            <span>Biểu đồ 9: Phân khúc Khách hàng & Mức độ Sử dụng Web</span>
                        </h3>
                        <p class="text-xs text-slate-400 mt-0.5">Cơ cấu khách trung thành (≥ 2 đơn), khách mua lần đầu, khách tiềm năng, phương thức đăng ký và trạng thái</p>
                    </div>
                    <div class="flex flex-wrap items-center gap-2">
                        <select id="chart9PeriodFilter" onchange="onChartPeriodChange(9, this.value)" class="per-chart-period border border-slate-200 rounded-lg px-2.5 py-1 text-xs text-slate-700 outline-none focus:border-primary bg-slate-50 font-medium">
                            <option value="all" selected>Kỳ mua sắm: Toàn thời gian</option>
                            <option value="7days">Kỳ: 7 ngày qua</option>
                            <option value="30days">Kỳ: 30 ngày qua</option>
                            <option value="thisMonth">Kỳ: Tháng này</option>
                            <option value="quarter">Kỳ: Quý này</option>
                            <option value="thisYear">Kỳ: Năm nay</option>
                            <option value="custom">Tùy chỉnh ngày...</option>
                        </select>
                        <select id="chart9ModeFilter" onchange="renderChart9_CustomerEngagement(lastChart9Data)" class="border border-slate-200 rounded-lg px-2.5 py-1 text-xs text-slate-700 outline-none focus:border-primary bg-slate-50 font-medium">
                            <option value="purchase" selected>Phân khúc Mua sắm (4 nhóm)</option>
                            <option value="account">Nguồn Tài khoản & Trạng thái</option>
                        </select>
                    </div>
                </div>
                <div id="chart9CustomDates" class="hidden flex-wrap items-center gap-1.5 bg-slate-50 p-2 mb-4 rounded-lg border border-slate-200 text-xs">
                    <span class="text-slate-500 font-semibold">Khoảng ngày phát sinh đơn:</span>
                    <input type="date" id="chart9StartDate" class="bg-white border border-slate-200 rounded px-2 py-0.5 text-xs text-slate-700">
                    <span class="text-slate-400">&rarr;</span>
                    <input type="date" id="chart9EndDate" class="bg-white border border-slate-200 rounded px-2 py-0.5 text-xs text-slate-700">
                    <button type="button" onclick="queryChart9Data()" class="px-2.5 py-0.5 bg-primary text-white font-bold rounded">Lọc</button>
                </div>
                <div class="grid grid-cols-1 lg:grid-cols-12 gap-8 items-center">
                    <div class="lg:col-span-5 relative h-[260px] w-full flex items-center justify-center">
                        <canvas id="customerEngagementChart"></canvas>
                    </div>
                    <div class="lg:col-span-7">
                        <div id="customerEngagementLegend" class="space-y-2.5 text-xs">
                            <!-- Dynamic Legend JS -->
                        </div>
                    </div>
                </div>
            </div>
        </div>

    </main>
</div>

<!-- MODAL DRILLDOWN SẢN PHẨM THEO DANH MỤC -->
<div id="categoryDrilldownModal" class="fixed inset-0 z-50 bg-black/60 backdrop-blur-sm hidden flex items-center justify-center p-4">
    <div class="bg-white rounded-2xl shadow-2xl w-full max-w-4xl max-h-[90vh] flex flex-col overflow-hidden border border-slate-200 animate-in fade-in zoom-in-95 duration-200" onclick="event.stopPropagation()">
        <!-- Header -->
        <div class="bg-gradient-to-r from-primary to-primary-container px-6 py-4 flex items-center justify-between text-white flex-shrink-0">
            <div class="flex items-center gap-2.5">
                <svg class="w-6 h-6 text-white"><use href="#icon-category"/></svg>
                <div>
                    <h3 id="drilldownCategoryTitle" class="font-bold text-lg leading-tight">Danh sách sản phẩm danh mục</h3>
                    <p id="drilldownCategorySubtitle" class="text-xs text-white/80">Chi tiết các mặt hàng hoa quả hiện có</p>
                </div>
            </div>
            <button type="button" onclick="closeCategoryDrilldown()" class="w-8 h-8 rounded-full bg-white/20 hover:bg-white/30 flex items-center justify-center transition-colors">
                <svg class="w-4 h-4 text-white"><use href="#icon-close"/></svg>
            </button>
        </div>

        <!-- Body Scrollable -->
        <div class="p-6 overflow-y-auto flex-1 space-y-4 text-xs">
            <div class="flex items-center justify-between">
                <span id="drilldownTotalBadge" class="px-3 py-1 bg-primary/10 text-primary font-bold text-xs rounded-full">0 sản phẩm</span>
                <input type="text" id="drilldownSearchInput" oninput="filterDrilldownProducts(this.value)" placeholder="Lọc nhanh tên sản phẩm..." class="border border-slate-300 rounded-lg px-3 py-1.5 text-xs outline-none focus:border-primary w-60">
            </div>

            <div class="border border-slate-200 rounded-xl overflow-hidden shadow-sm">
                <table class="w-full text-left border-collapse text-xs">
                    <thead class="bg-slate-50 text-slate-600 font-bold border-b border-slate-200">
                    <tr>
                        <th class="py-3 px-4">Mã SP</th>
                        <th class="py-3 px-4">Hình ảnh</th>
                        <th class="py-3 px-4">Tên sản phẩm</th>
                        <th class="py-3 px-4">Giá bán</th>
                        <th class="py-3 px-4 text-center">Tồn kho</th>
                        <th class="py-3 px-4 text-center">Trạng thái</th>
                    </tr>
                    </thead>
                    <tbody id="drilldownProductTbody" class="divide-y divide-slate-100">
                    </tbody>
                </table>
            </div>
        </div>

        <!-- Footer -->
        <div class="px-6 py-3 bg-slate-50 border-t border-slate-200 flex justify-end flex-shrink-0">
            <button type="button" onclick="closeCategoryDrilldown()" class="px-4 py-2 bg-slate-200 hover:bg-slate-300 text-slate-700 text-xs font-bold rounded-lg transition-colors">
                Đóng lại
            </button>
        </div>
    </div>
</div>

<script>
    // Khởi tạo các biến chứa instance của 9 Chart & bộ nhớ đệm dữ liệu từng biểu đồ
    let chart1_revenue = null;
    let chart2_payment = null;
    let chart3_orderStatus = null;
    let chart4_topProducts = null;
    let chart5_category = null;
    let chart6_orderTrends = null;
    let chart7_shipper = null;
    let chart8_deliverySlot = null;
    let chart9_engagement = null;

    let lastChart1Data = null;
    let lastChart2Data = null;
    let lastChart3Data = null;
    let lastChart4Data = null;
    let lastChart5Data = null;
    let lastChart6Data = null;
    let lastChart7Data = null;
    let lastChart8Data = null;
    let lastChart9Data = null;

    let currentFilterType = 'all';
    let currentStartDate = '';
    let currentEndDate = '';
    let currentDrilldownProducts = [];

    const currencyFmt = new Intl.NumberFormat('vi-VN', { style: 'currency', currency: 'VND' });

    function computeDateRangeFromPreset(preset) {
        const today = new Date();
        const formatDate = (d) => {
            const y = d.getFullYear();
            const m = String(d.getMonth() + 1).padStart(2, '0');
            const day = String(d.getDate()).padStart(2, '0');
            return y + '-' + m + '-' + day;
        };
        let sDate = '';
        let eDate = formatDate(today);
        if (preset === 'today') {
            sDate = eDate;
        } else if (preset === '7days') {
            const d = new Date();
            d.setDate(d.getDate() - 7);
            sDate = formatDate(d);
        } else if (preset === '30days') {
            const d = new Date();
            d.setDate(d.getDate() - 30);
            sDate = formatDate(d);
        } else if (preset === 'thisMonth') {
            const d = new Date(today.getFullYear(), today.getMonth(), 1);
            sDate = formatDate(d);
        } else if (preset === 'quarter') {
            const currentQuarter = Math.floor(today.getMonth() / 3);
            const d = new Date(today.getFullYear(), currentQuarter * 3, 1);
            sDate = formatDate(d);
        } else if (preset === 'thisYear') {
            const d = new Date(today.getFullYear(), 0, 1);
            sDate = formatDate(d);
        } else {
            sDate = '';
            eDate = '';
        }
        return { startDate: sDate, endDate: eDate };
    }

    // HÀM TẢI TOÀN BỘ DỮ LIỆU ĐỒNG BỘ 9 BIỂU ĐỒ & CÁC THẺ KPI
    function loadAllDashboardData(startDate, endDate, filterType) {
        currentStartDate = startDate || '';
        currentEndDate = endDate || '';
        currentFilterType = filterType || currentFilterType;

        const params = new URLSearchParams();
        if (currentStartDate) params.append('startDate', currentStartDate);
        if (currentEndDate) params.append('endDate', currentEndDate);
        if (currentFilterType) params.append('filter', currentFilterType);

        fetch('${pageContext.request.contextPath}/api/dashboard-overview?' + params.toString())
            .then(res => res.json())
            .then(data => {
                // 1. Cập nhật 4 thẻ KPI kinh doanh
                updateKpiCards(data.kpiMetrics);

                // 2. Vẽ 8 biểu đồ kinh doanh & vận hành
                renderChart1_RevenueBar(data.revenueData);
                renderChart2_PaymentMethod(data.paymentData);
                renderChart3_OrderStatus(data.orderStatusData);
                renderChart4_TopProducts(data.topProductsData);
                renderChart5_Category(data.categoryData);
                renderChart6_OrderTrends(data.orderTrendsData);
                renderChart7_Shipper(data.shipperData);
                renderChart8_DeliverySlots(data.deliverySlotsData);

                // 3. Cập nhật KPI & Vẽ biểu đồ phân khúc khách hàng (Biểu đồ 9)
                updateCustomerKpiCards(data.customerEngagementData);
                renderChart9_CustomerEngagement(data.customerEngagementData);
            })
            .catch(err => console.error('Lỗi khi tải dữ liệu Dashboard tổng quan:', err));
    }

    // 1. CẬP NHẬT 4 THẺ KPI
    function updateKpiCards(metrics) {
        if (!metrics) return;
        const revEl = document.getElementById('kpiTotalRevenue');
        const costEl = document.getElementById('kpiTotalCost');
        const profitEl = document.getElementById('kpiGrossProfit');
        const marginEl = document.getElementById('kpiProfitMargin');
        const ordersEl = document.getElementById('kpiTotalOrders');
        const rateEl = document.getElementById('kpiSuccessRate');

        if (revEl && metrics.totalRevenue !== undefined) revEl.innerText = currencyFmt.format(metrics.totalRevenue);
        if (costEl && metrics.totalCost !== undefined) costEl.innerText = currencyFmt.format(metrics.totalCost);
        if (profitEl && metrics.grossProfit !== undefined) profitEl.innerText = currencyFmt.format(metrics.grossProfit);
        if (marginEl && metrics.profitMargin !== undefined) marginEl.innerText = metrics.profitMargin + '%';
        if (ordersEl && metrics.totalOrders !== undefined) ordersEl.innerText = metrics.totalOrders;
        if (rateEl && metrics.completionRate !== undefined) rateEl.innerText = metrics.completionRate + '%';
    }

    // BIỂU ĐỒ 1: CỘT KÉP DOANH THU, LỢI NHUẬN GỘP & GIÁ VỐN COGS
    function renderChart1_RevenueBar(data) {
        if (!data) return;
        lastChart1Data = data;
        const ctx = document.getElementById('revenueBarChart').getContext('2d');
        if (chart1_revenue) chart1_revenue.destroy();

        const modeSel = document.getElementById('chart1MetricMode');
        const mode = modeSel ? modeSel.value : 'all';

        const datasets = [
            {
                label: 'Doanh thu thuần',
                data: data.currentData || [],
                backgroundColor: '#84cc16',
                borderRadius: 6,
                barPercentage: 0.72
            }
        ];
        if (mode === 'all' || mode === 'rev_profit') {
            datasets.push({
                label: 'Lợi nhuận gộp',
                data: data.profitData || [],
                backgroundColor: '#10b981',
                borderRadius: 6,
                barPercentage: 0.72
            });
        }
        if (mode === 'all' || mode === 'rev_cost') {
            datasets.push({
                label: 'Giá vốn (COGS)',
                data: data.costData || [],
                type: mode === 'rev_cost' ? 'bar' : 'line',
                backgroundColor: '#f97316',
                borderColor: '#f97316',
                borderWidth: 2,
                borderRadius: 6,
                pointBackgroundColor: '#ffffff',
                pointBorderColor: '#f97316',
                pointRadius: 4,
                fill: false,
                tension: 0.3
            });
        }

        const revSum = (data.currentData || []).reduce((a, b) => a + b, 0);
        const costSum = (data.costData || []).reduce((a, b) => a + b, 0);
        const profitSum = (data.profitData || []).reduce((a, b) => a + b, 0);
        const ordSum = (data.orderCounts || []).reduce((a, b) => a + b, 0);
        const marginPct = revSum > 0 ? Math.round((profitSum / revSum * 100) * 10) / 10 : 0;

        const strip = document.getElementById('chart1SummaryStrip');
        if (strip) {
            strip.innerHTML =
                '<div class="p-2 rounded-xl bg-lime-50/70 border border-lime-200/70 flex items-center justify-between">' +
                    '<span class="text-slate-500">Doanh thu kỳ:</span>' +
                    '<strong class="text-lime-700">' + currencyFmt.format(revSum) + '</strong>' +
                '</div>' +
                '<div class="p-2 rounded-xl bg-amber-50/70 border border-amber-200/70 flex items-center justify-between">' +
                    '<span class="text-slate-500">Giá vốn (COGS):</span>' +
                    '<strong class="text-amber-700">' + currencyFmt.format(costSum) + '</strong>' +
                '</div>' +
                '<div class="p-2 rounded-xl bg-emerald-50/70 border border-emerald-200/70 flex items-center justify-between">' +
                    '<span class="text-slate-500">Lợi nhuận (' + marginPct + '%):</span>' +
                    '<strong class="text-emerald-700">' + currencyFmt.format(profitSum) + '</strong>' +
                '</div>' +
                '<div class="p-2 rounded-xl bg-blue-50/70 border border-blue-200/70 flex items-center justify-between">' +
                    '<span class="text-slate-500">Đơn hạch toán:</span>' +
                    '<strong class="text-blue-700">' + ordSum + ' đơn</strong>' +
                '</div>';
        }

        chart1_revenue = new Chart(ctx, {
            type: 'bar',
            data: {
                labels: data.labels,
                datasets: datasets
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                interaction: { mode: 'index', intersect: false },
                plugins: {
                    legend: { position: 'top', labels: { usePointStyle: true, font: { size: 11, weight: '600' } } },
                    tooltip: {
                        callbacks: {
                            label: ctx => ctx.dataset.label + ': ' + currencyFmt.format(ctx.parsed.y),
                            afterBody: items => {
                                const idx = items[0].dataIndex;
                                const ordCnt = (data.orderCounts && data.orderCounts[idx] !== undefined) ? data.orderCounts[idx] : null;
                                return ordCnt !== null ? ('Số đơn hoàn tất: ' + ordCnt + ' đơn') : '';
                            }
                        }
                    }
                },
                scales: {
                    y: {
                        beginAtZero: true,
                        ticks: {
                            callback: val => new Intl.NumberFormat('vi-VN', { notation: 'compact', compactDisplay: 'short' }).format(val) + ' ₫'
                        }
                    }
                }
            }
        });
    }

    function updateChart1MetricView() {
        if (lastChart1Data) renderChart1_RevenueBar(lastChart1Data);
    }

    // BIỂU ĐỒ 2: CƠ CẤU PHƯƠNG THỨC THANH TOÁN (DOUGHNUT CHART - HIỂN THỊ ĐẦY ĐỦ 3 KÊNH)
    function renderChart2_PaymentMethod(data) {
        if (!data) return;
        lastChart2Data = data;
        const ctx = document.getElementById('paymentMethodChart').getContext('2d');
        if (chart2_payment) chart2_payment.destroy();

        const colors = ['#eab308', '#3b82f6', '#ec4899', '#8b5cf6'];
        const metricSel = document.getElementById('chart2MetricFilter');
        const metric = metricSel ? metricSel.value : 'amount';

        const labels = (data.labels && data.labels.length > 0)
            ? data.labels
            : ['Tiền mặt khi nhận (COD)', 'Thanh toán VNPay QR', 'Ví điện tử MoMo'];
        const amounts = (data.amounts && data.amounts.length > 0) ? data.amounts : [0, 0, 0];
        const counts = (data.counts && data.counts.length > 0) ? data.counts : [0, 0, 0];
        const series = (metric === 'count') ? counts : amounts;
        const totalSeries = series.reduce((a, b) => a + b, 0);
        const hasData = totalSeries > 0;
        const totalRev = amounts.reduce((a, b) => a + b, 0);
        const totalOrd = counts.reduce((a, b) => a + b, 0);

        chart2_payment = new Chart(ctx, {
            type: 'doughnut',
            data: {
                labels: hasData ? labels : ['Chưa có giao dịch'],
                datasets: [{
                    data: hasData ? series : [1],
                    backgroundColor: hasData ? colors : ['#e2e8f0'],
                    borderWidth: 2,
                    borderColor: '#ffffff'
                }]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                cutout: '66%',
                plugins: {
                    legend: { display: false },
                    tooltip: {
                        callbacks: {
                            label: function(ctx) {
                                if (!hasData) return 'Chưa có giao dịch trong khoảng thời gian này';
                                const idx = ctx.dataIndex;
                                const amt = amounts[idx] || 0;
                                const cnt = counts[idx] || 0;
                                const pct = totalSeries > 0 ? Math.round((series[idx] / totalSeries * 100) * 10) / 10 : 0;
                                return ctx.label + ': ' + cnt + ' đơn • ' + currencyFmt.format(amt) + ' (' + pct + '%)';
                            }
                        }
                    }
                }
            }
        });

        // Legend luôn hiển thị đầy đủ cả 3 kênh thanh toán kèm Số đơn + Doanh thu + %
        const legend = document.getElementById('paymentMethodLegend');
        if (legend) {
            let html = '<div class="flex items-center justify-between px-2 py-1 rounded-lg bg-amber-50/70 border border-amber-200/60 text-[11px] font-semibold text-amber-900 mb-1">' +
                '<span>Tổng: ' + totalOrd + ' đơn</span>' +
                '<span>' + currencyFmt.format(totalRev) + '</span>' +
                '</div>';
            labels.forEach((label, idx) => {
                const amt = amounts[idx] || 0;
                const cnt = counts[idx] || 0;
                const pct = totalSeries > 0 ? Math.round((series[idx] / totalSeries * 100) * 10) / 10 : 0;
                html += '<div class="flex items-center justify-between p-1.5 rounded-lg bg-slate-50 border border-slate-100 hover:bg-slate-100 transition-colors">' +
                    '<div class="flex items-center gap-2 truncate">' +
                    '<span class="w-2.5 h-2.5 rounded-full flex-shrink-0" style="background-color:' + colors[idx % colors.length] + '"></span>' +
                    '<span class="font-medium text-slate-700 truncate" title="' + label + '">' + label + '</span>' +
                    '</div>' +
                    '<div class="text-right flex items-center gap-1.5 flex-shrink-0">' +
                    '<span class="text-[11px] font-semibold text-slate-600">' + cnt + ' đơn</span>' +
                    '<span class="text-slate-300">•</span>' +
                    '<span class="font-bold text-slate-900">' + new Intl.NumberFormat('vi-VN', { notation: 'compact' }).format(amt) + '₫</span>' +
                    '<span class="text-[10px] text-slate-500 font-semibold bg-white px-1.5 py-0.5 rounded border border-slate-200">' + pct + '%</span>' +
                    '</div>' +
                    '</div>';
            });
            legend.innerHTML = html;
        }
    }

    // BIỂU ĐỒ 3: PHÂN BỔ TRẠNG THÁI ĐƠN HÀNG (HỖ TRỢ 4 NHÓM TỔNG HỢP & CHI TIẾT 7 TRẠNG THÁI)
    function renderChart3_OrderStatus(data) {
        if (!data) return;
        lastChart3Data = data;

        const modeSel = document.getElementById('chart3ModeFilter');
        const metricSel = document.getElementById('chart3MetricFilter');
        const viewMode = modeSel ? modeSel.value : 'group';
        const metric = metricSel ? metricSel.value : 'count';

        const isDetail = (viewMode === 'detail' && data.detailLabels && data.detailLabels.length > 0);
        const defaultLabels = ['Giao thành công', 'Đang vận chuyển', 'Chờ xử lý', 'Giao thất bại / Hủy'];
        const labels = isDetail ? data.detailLabels : ((data.labels && data.labels.length > 0) ? data.labels : defaultLabels);
        const counts = isDetail ? (data.detailCounts || []) : ((data.counts && data.counts.length > 0) ? data.counts : [0, 0, 0, 0]);
        const amounts = isDetail ? (data.detailAmounts || []) : ((data.amounts && data.amounts.length > 0) ? data.amounts : [0, 0, 0, 0]);

        const colors = isDetail
            ? ['#16a34a', '#10b981', '#0ea5e9', '#6366f1', '#f59e0b', '#f43f5e', '#dc2626']
            : ['#22c55e', '#3b82f6', '#f59e0b', '#ef4444'];

        const ctx = document.getElementById('orderStatusChart').getContext('2d');
        if (chart3_orderStatus) chart3_orderStatus.destroy();

        const series = (metric === 'amount') ? amounts : counts;
        const seriesTotal = series.reduce((a, b) => a + b, 0);
        const totalOrders = counts.reduce((a, b) => a + b, 0);
        const totalAmount = amounts.reduce((a, b) => a + b, 0);
        const hasOrders = seriesTotal > 0;

        chart3_orderStatus = new Chart(ctx, {
            type: 'doughnut',
            data: {
                labels: hasOrders ? labels : ['Chưa có đơn hàng'],
                datasets: [{
                    data: hasOrders ? series : [1],
                    backgroundColor: hasOrders ? colors : ['#e2e8f0'],
                    borderWidth: 2,
                    borderColor: '#ffffff'
                }]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                cutout: '66%',
                plugins: {
                    legend: { display: false },
                    tooltip: {
                        callbacks: {
                            label: function(ctx) {
                                if (!hasOrders) return 'Chưa có đơn hàng trong khoảng thời gian này';
                                const idx = ctx.dataIndex;
                                const count = counts[idx] || 0;
                                const amt = amounts[idx] || 0;
                                const pct = seriesTotal > 0 ? Math.round((series[idx] / seriesTotal * 100) * 10) / 10 : 0;
                                return ctx.label + ': ' + count + ' đơn (' + currencyFmt.format(amt) + ') - ' + pct + '%';
                            }
                        }
                    }
                }
            }
        });

        // Legend hiển thị đầy đủ Số đơn + Giá trị tiền + Tỷ lệ %
        const legend = document.getElementById('orderStatusLegend');
        if (legend) {
            let html = '<div class="flex items-center justify-between px-2 py-1 rounded-lg bg-blue-50/70 border border-blue-200/60 text-[11px] font-semibold text-blue-900 mb-1">' +
                '<span>Tổng: ' + totalOrders + ' đơn hàng</span>' +
                '<span>' + currencyFmt.format(totalAmount) + '</span>' +
                '</div>';
            labels.forEach((label, idx) => {
                const count = counts[idx] || 0;
                const amt = amounts[idx] || 0;
                const pct = seriesTotal > 0 ? Math.round((series[idx] / seriesTotal * 100) * 10) / 10 : 0;
                html += '<div class="flex items-center justify-between p-1.5 rounded-lg bg-slate-50 border border-slate-100 hover:bg-slate-100 transition-colors">' +
                    '<div class="flex items-center gap-2 truncate">' +
                    '<span class="w-2.5 h-2.5 rounded-full flex-shrink-0" style="background-color:' + colors[idx % colors.length] + '"></span>' +
                    '<span class="font-medium text-slate-700 truncate" title="' + label + '">' + label + '</span>' +
                    '</div>' +
                    '<div class="text-right flex items-center gap-1.5 flex-shrink-0">' +
                    '<span class="font-bold text-slate-900">' + count + ' đơn</span>' +
                    '<span class="text-slate-300">•</span>' +
                    '<span class="text-[11px] font-semibold text-emerald-700">' + new Intl.NumberFormat('vi-VN', { notation: 'compact' }).format(amt) + '₫</span>' +
                    '<span class="text-[10px] text-slate-500 font-semibold bg-white px-1.5 py-0.5 rounded border border-slate-200">' + pct + '%</span>' +
                    '</div>' +
                    '</div>';
            });
            legend.innerHTML = html;
        }
    }

    // BIỂU ĐỒ 4: TOP SẢN PHẨM BÁN CHẠY NHẤT (THEO SẢN LƯỢNG / DOANH THU / SỐ ĐƠN)
    function renderChart4_TopProducts(data) {
        if (!data) return;
        lastChart4Data = data;
        const ctx = document.getElementById('topProductsChart').getContext('2d');
        if (chart4_topProducts) chart4_topProducts.destroy();

        const metricSel = document.getElementById('chart4MetricFilter');
        const metric = metricSel ? metricSel.value : 'quantity';

        const limitSel = document.getElementById('chart4LimitFilter');
        const topN = (data.labels && data.labels.length > 0) ? data.labels.length : (limitSel ? limitSel.value : 5);
        const qtySum = (data.quantities || []).reduce((a, b) => a + b, 0);
        const revSum = (data.revenues || []).reduce((a, b) => a + b, 0);
        const topName = (data.labels && data.labels.length > 0 && qtySum > 0) ? data.labels[0] : 'Chưa có dữ liệu';
        const strip4 = document.getElementById('chart4SummaryStrip');
        if (strip4) {
            strip4.innerHTML =
                '<div class="p-2 rounded-xl bg-emerald-50/70 border border-emerald-200/70 flex items-center justify-between gap-2 truncate">' +
                    '<span class="text-slate-500 flex-shrink-0">Dẫn đầu #1:</span>' +
                    '<strong class="text-emerald-700 truncate" title="' + topName + '">' + topName + '</strong>' +
                '</div>' +
                '<div class="p-2 rounded-xl bg-lime-50/70 border border-lime-200/70 flex items-center justify-between">' +
                    '<span class="text-slate-500">Tổng SL Top ' + topN + ':</span>' +
                    '<strong class="text-lime-700">' + qtySum + ' sản phẩm</strong>' +
                '</div>' +
                '<div class="p-2 rounded-xl bg-sky-50/70 border border-sky-200/70 flex items-center justify-between">' +
                    '<span class="text-slate-500">Doanh thu Top ' + topN + ':</span>' +
                    '<strong class="text-sky-700">' + currencyFmt.format(revSum) + '</strong>' +
                '</div>';
        }

        let datasetLabel = 'Số lượng bán (Kg / Hộp)';
        let datasetData = data.quantities || [];
        let barColor = '#10b981';

        if (metric === 'revenue') {
            datasetLabel = 'Doanh thu đóng góp (₫)';
            datasetData = data.revenues || [];
            barColor = '#0ea5e9';
        } else if (metric === 'orders') {
            datasetLabel = 'Số đơn hàng có mua';
            datasetData = data.orderCounts || data.quantities || [];
            barColor = '#8b5cf6';
        }

        chart4_topProducts = new Chart(ctx, {
            type: 'bar',
            data: {
                labels: data.labels,
                datasets: [{
                    label: datasetLabel,
                    data: datasetData,
                    backgroundColor: barColor,
                    borderRadius: 6,
                    barPercentage: 0.72
                }]
            },
            options: {
                indexAxis: 'y',
                responsive: true,
                maintainAspectRatio: false,
                plugins: {
                    legend: { display: true, position: 'top', labels: { usePointStyle: true, font: { size: 11, weight: '600' } } },
                    tooltip: {
                        callbacks: {
                            label: function(ctx) {
                                const idx = ctx.dataIndex;
                                const qty = data.quantities ? data.quantities[idx] : 0;
                                const rev = data.revenues ? data.revenues[idx] : 0;
                                const ord = data.orderCounts ? data.orderCounts[idx] : 0;
                                return 'Sản lượng: ' + qty + ' Kg/Hộp • Doanh thu: ' + currencyFmt.format(rev) + ' • ' + ord + ' đơn';
                            }
                        }
                    }
                },
                scales: {
                    x: {
                        beginAtZero: true,
                        ticks: {
                            callback: val => metric === 'revenue'
                                ? new Intl.NumberFormat('vi-VN', { notation: 'compact' }).format(val) + ' ₫'
                                : val
                        }
                    }
                }
            }
        });
    }

    // BIỂU ĐỒ 5: CƠ CẤU DANH MỤC & TỒN KHO SẢN PHẨM
    function renderChart5_Category(data) {
        if (!data) return;
        lastChart5Data = data;
        const ctx = document.getElementById('categoryChart').getContext('2d');
        if (chart5_category) chart5_category.destroy();

        const catColors = ['#10b981', '#f59e0b', '#84cc16', '#8b5cf6', '#06b6d4', '#ec4899', '#3b82f6', '#f97316', '#14b8a6', '#6366f1'];
        const metricSel = document.getElementById('chart5MetricFilter');
        const metric = metricSel ? metricSel.value : 'total';

        const totalCounts = data.productCounts || [];
        const inStockCounts = data.inStockCounts || [];
        const outStockCounts = data.outOfStockCounts || [];

        let activeCounts = totalCounts;
        let unitLabel = 'SKU';
        if (metric === 'inStock') {
            activeCounts = inStockCounts;
            unitLabel = 'Còn hàng';
        } else if (metric === 'outOfStock') {
            activeCounts = outStockCounts;
            unitLabel = 'Hết hàng';
        }

        const sumActive = activeCounts.reduce((a, b) => a + b, 0);
        const hasSlices = sumActive > 0;

        chart5_category = new Chart(ctx, {
            type: 'doughnut',
            data: {
                labels: hasSlices ? data.labels : ['Không có sản phẩm ở trạng thái này'],
                datasets: [{
                    data: hasSlices ? activeCounts : [1],
                    backgroundColor: hasSlices ? catColors : ['#e2e8f0'],
                    borderWidth: 2,
                    borderColor: '#ffffff',
                    hoverOffset: 6
                }]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                cutout: '62%',
                plugins: {
                    legend: { display: false },
                    tooltip: {
                        callbacks: {
                            label: function(ctx) {
                                if (!hasSlices) return '0 sản phẩm';
                                const idx = ctx.dataIndex;
                                const tot = totalCounts[idx] || 0;
                                const inSt = inStockCounts[idx] || 0;
                                const outSt = outStockCounts[idx] || 0;
                                const pct = Math.round(((activeCounts[idx] || 0) / sumActive) * 100);
                                return ctx.label + ': Tổng ' + tot + ' SKU (Còn: ' + inSt + ' • Hết: ' + outSt + ') - ' + pct + '%';
                            }
                        }
                    }
                },
                onClick: (event, elements) => {
                    if (elements.length > 0 && hasSlices) {
                        const index = elements[0].index;
                        if (data.categories && data.categories[index]) {
                            selectCategorySlice(data.categories[index].id);
                        }
                    }
                }
            }
        });

        // Tạo Legend danh mục chi tiết bên phải kèm Còn hàng / Hết hàng
        const legendContainer = document.getElementById('categoryDoughnutLegend');
        if (legendContainer && data.labels) {
            let html = '';
            const totalAll = sumActive || 1;
            data.labels.forEach((name, idx) => {
                const tot = totalCounts[idx] || 0;
                const inSt = inStockCounts[idx] || 0;
                const outSt = outStockCounts[idx] || 0;
                const val = activeCounts[idx] || 0;
                const pct = sumActive > 0 ? Math.round((val / totalAll) * 100) : 0;
                const color = catColors[idx % catColors.length];
                const catId = (data.categories && data.categories[idx]) ? data.categories[idx].id : (idx + 1);

                html += '<div onclick="selectCategorySlice(' + catId + ')" class="flex items-center justify-between p-2 rounded-xl bg-slate-50 border border-slate-100 hover:bg-slate-100 hover:border-slate-200 cursor-pointer transition-all" title="Bấm để xem sản phẩm trong danh mục">' +
                    '<div class="flex items-center gap-2 truncate">' +
                    '<span class="w-2.5 h-2.5 rounded-full flex-shrink-0" style="background-color:' + color + '"></span>' +
                    '<div class="truncate">' +
                        '<div class="font-semibold text-slate-700 truncate text-[11px]">' + name + '</div>' +
                        '<div class="text-[10px] text-slate-400">Còn: <strong class="text-emerald-600">' + inSt + '</strong> • Hết: <strong class="text-rose-500">' + outSt + '</strong></div>' +
                    '</div>' +
                    '</div>' +
                    '<div class="text-right flex items-center gap-1.5 flex-shrink-0">' +
                    '<span class="font-bold text-slate-900 text-xs">' + val + ' ' + unitLabel + '</span>' +
                    '<span class="text-[10px] text-slate-500 font-semibold bg-white px-1.5 py-0.5 rounded border border-slate-200">' + pct + '%</span>' +
                    '</div>' +
                    '</div>';
            });
            legendContainer.innerHTML = html;
        }
    }

    function selectCategorySlice(catId) {
        const sel = document.getElementById('categorySelectFilter');
        if (sel) {
            sel.value = catId;
            openCategoryDrilldown();
        }
    }

    // BIỂU ĐỒ 6: XU HƯỚNG ĐƠN HÀNG (HIỂN THỊ ĐẦY ĐỦ 4 NHÓM TRẠNG THÁI THEO THỜI GIAN)
    function renderChart6_OrderTrends(data) {
        if (!data) return;
        lastChart6Data = data;
        const ctx = document.getElementById('orderTrendsChart').getContext('2d');
        if (chart6_orderTrends) chart6_orderTrends.destroy();

        const gradient = ctx.createLinearGradient(0, 0, 0, 250);
        gradient.addColorStop(0, 'rgba(14, 165, 233, 0.32)');
        gradient.addColorStop(1, 'rgba(14, 165, 233, 0.01)');

        const labels = (data.labels && data.labels.length > 0) ? data.labels : ['Chưa có dữ liệu'];
        const totalOrders = (data.totalOrders && data.totalOrders.length > 0) ? data.totalOrders : [0];
        const successOrders = (data.successOrders && data.successOrders.length > 0) ? data.successOrders : [0];
        const processingOrders = (data.processingOrders && data.processingOrders.length > 0) ? data.processingOrders : totalOrders.map(() => 0);
        const failedOrders = (data.failedOrders && data.failedOrders.length > 0) ? data.failedOrders : totalOrders.map(() => 0);

        chart6_orderTrends = new Chart(ctx, {
            type: 'line',
            data: {
                labels: labels,
                datasets: [
                    {
                        label: 'Tổng đơn hàng',
                        data: totalOrders,
                        borderColor: '#0284c7',
                        backgroundColor: gradient,
                        fill: true,
                        tension: 0.35,
                        pointRadius: 4
                    },
                    {
                        label: 'Giao thành công',
                        data: successOrders,
                        borderColor: '#22c55e',
                        borderWidth: 2,
                        pointRadius: 3,
                        fill: false,
                        tension: 0.35
                    },
                    {
                        label: 'Đang xử lý / Giao',
                        data: processingOrders,
                        borderColor: '#f59e0b',
                        borderDash: [4, 3],
                        pointRadius: 3,
                        fill: false,
                        tension: 0.35
                    },
                    {
                        label: 'Thất bại / Đã hủy',
                        data: failedOrders,
                        borderColor: '#ef4444',
                        borderDash: [2, 2],
                        pointRadius: 3,
                        fill: false,
                        tension: 0.35
                    }
                ]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                interaction: { mode: 'index', intersect: false },
                plugins: {
                    legend: { position: 'top', labels: { usePointStyle: true, font: { size: 11, weight: '600' } } }
                },
                scales: {
                    y: { beginAtZero: true }
                }
            }
        });
    }

    // BIỂU ĐỒ 7: HIỆU SUẤT SHIPPER (HIỂN THỊ ĐẦY ĐỦ GIAO THÀNH CÔNG, ĐANG GIAO, THẤT BẠI & TỶ LỆ %)
    function renderChart7_Shipper(data) {
        if (!data) return;
        lastChart7Data = data;
        const ctx = document.getElementById('shipperPerformanceChart').getContext('2d');
        if (chart7_shipper) chart7_shipper.destroy();

        const metricSel = document.getElementById('chart7MetricFilter');
        const metric = metricSel ? metricSel.value : 'counts';

        const datasets = (metric === 'rate')
            ? [
                {
                    label: 'Tỷ lệ giao thành công (%)',
                    data: data.successRates || [],
                    backgroundColor: '#6366f1',
                    borderRadius: 6
                }
            ]
            : [
                {
                    label: 'Giao thành công',
                    data: data.deliveredCounts || [],
                    backgroundColor: '#22c55e',
                    borderRadius: 6
                },
                {
                    label: 'Đang giao',
                    data: data.shippingCounts || [],
                    backgroundColor: '#0ea5e9',
                    borderRadius: 6
                },
                {
                    label: 'Giao thất bại / Hoàn',
                    data: data.failedCounts || [],
                    backgroundColor: '#f43f5e',
                    borderRadius: 6
                }
            ];

        chart7_shipper = new Chart(ctx, {
            type: 'bar',
            data: {
                labels: data.labels,
                datasets: datasets
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                interaction: { mode: 'index', intersect: false },
                plugins: {
                    legend: { position: 'top', labels: { usePointStyle: true, font: { size: 11, weight: '600' } } },
                    tooltip: {
                        callbacks: {
                            afterBody: function(items) {
                                const idx = items[0].dataIndex;
                                const del = data.deliveredCounts ? data.deliveredCounts[idx] : 0;
                                const ship = data.shippingCounts ? data.shippingCounts[idx] : 0;
                                const fail = data.failedCounts ? data.failedCounts[idx] : 0;
                                const rate = data.successRates ? data.successRates[idx] : 100;
                                return 'Tổng phụ trách: ' + (del + ship + fail) + ' đơn • Tỷ lệ thành công: ' + rate + '%';
                            }
                        }
                    }
                },
                scales: {
                    y: {
                        beginAtZero: true,
                        max: metric === 'rate' ? 100 : undefined
                    }
                }
            }
        });
    }

    // BIỂU ĐỒ 8: PHÂN BỔ KHUNG GIỜ GIAO HÀNG (HIỂN THỊ ĐẦY ĐỦ 4 KHUNG GIỜ + SỐ ĐƠN & DOANH THU)
    function renderChart8_DeliverySlots(data) {
        if (!data) return;
        lastChart8Data = data;
        const ctx = document.getElementById('deliverySlotChart').getContext('2d');
        if (chart8_deliverySlot) chart8_deliverySlot.destroy();

        const colors = ['#0d9488', '#0284c7', '#f59e0b', '#6366f1'];
        const metricSel = document.getElementById('chart8MetricFilter');
        const metric = metricSel ? metricSel.value : 'count';

        const labels = (data.labels && data.labels.length > 0)
            ? data.labels
            : ['Hỏa tốc 1 - 2 Giờ', 'Buổi Sáng (8h - 12h)', 'Buổi Chiều (14h - 18h)', 'Buổi Tối (18h - 21h)'];
        const counts = (data.counts && data.counts.length > 0) ? data.counts : [0, 0, 0, 0];
        const amounts = (data.amounts && data.amounts.length > 0) ? data.amounts : [0, 0, 0, 0];
        const series = (metric === 'amount') ? amounts : counts;
        const totalSeries = series.reduce((a, b) => a + b, 0);
        const totalOrd = counts.reduce((a, b) => a + b, 0);
        const totalAmt = amounts.reduce((a, b) => a + b, 0);
        const hasData = totalSeries > 0;

        chart8_deliverySlot = new Chart(ctx, {
            type: 'doughnut',
            data: {
                labels: hasData ? labels : ['Chưa có đơn hàng'],
                datasets: [{
                    data: hasData ? series : [1],
                    backgroundColor: hasData ? colors : ['#e2e8f0'],
                    borderWidth: 2,
                    borderColor: '#ffffff'
                }]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                cutout: '66%',
                plugins: {
                    legend: { display: false },
                    tooltip: {
                        callbacks: {
                            label: function(ctx) {
                                if (!hasData) return 'Chưa có đơn hàng trong khoảng thời gian này';
                                const idx = ctx.dataIndex;
                                const count = counts[idx] || 0;
                                const amt = amounts[idx] || 0;
                                const pct = totalSeries > 0 ? Math.round((series[idx] / totalSeries * 100) * 10) / 10 : 0;
                                return ctx.label + ': ' + count + ' đơn (' + currencyFmt.format(amt) + ') - ' + pct + '%';
                            }
                        }
                    }
                }
            }
        });

        // Legend luôn hiển thị đầy đủ cả 4 khung giờ kèm Số đơn + Doanh thu + %
        const legend = document.getElementById('deliverySlotLegend');
        if (legend) {
            let html = '<div class="flex items-center justify-between px-2 py-1 rounded-lg bg-teal-50/70 border border-teal-200/60 text-[11px] font-semibold text-teal-900 mb-1">' +
                '<span>Tổng: ' + totalOrd + ' đơn</span>' +
                '<span>' + currencyFmt.format(totalAmt) + '</span>' +
                '</div>';
            labels.forEach((label, idx) => {
                const count = counts[idx] || 0;
                const amt = amounts[idx] || 0;
                const pct = totalSeries > 0 ? Math.round((series[idx] / totalSeries * 100) * 10) / 10 : 0;
                html += '<div class="flex items-center justify-between p-1.5 rounded-lg bg-slate-50 border border-slate-100 hover:bg-slate-100 transition-colors">' +
                    '<div class="flex items-center gap-2 truncate">' +
                    '<span class="w-2.5 h-2.5 rounded-full flex-shrink-0" style="background-color:' + colors[idx % colors.length] + '"></span>' +
                    '<span class="font-medium text-slate-700 truncate" title="' + label + '">' + label + '</span>' +
                    '</div>' +
                    '<div class="text-right flex items-center gap-1.5 flex-shrink-0">' +
                    '<span class="font-bold text-slate-900">' + count + ' đơn</span>' +
                    '<span class="text-slate-300">•</span>' +
                    '<span class="text-[11px] font-semibold text-teal-700">' + new Intl.NumberFormat('vi-VN', { notation: 'compact' }).format(amt) + '₫</span>' +
                    '<span class="text-[10px] text-slate-500 font-semibold bg-white px-1.5 py-0.5 rounded border border-slate-200">' + pct + '%</span>' +
                    '</div>' +
                    '</div>';
            });
            legend.innerHTML = html;
        }
    }

    // =========================================================================
    // TRUY VẤN RIÊNG CHO TỪNG BIỂU ĐỒ (BIỂU ĐỒ 2, 3, 4, 7, 8, 9)
    // =========================================================================
    function onChartPeriodChange(chartNum, val) {
        const customBox = document.getElementById('chart' + chartNum + 'CustomDates');
        if (val === 'custom') {
            if (customBox) {
                customBox.classList.remove('hidden');
                customBox.classList.add('flex');
            }
            return;
        }
        if (customBox) {
            customBox.classList.add('hidden');
            customBox.classList.remove('flex');
        }
        const range = computeDateRangeFromPreset(val);
        const sInput = document.getElementById('chart' + chartNum + 'StartDate');
        const eInput = document.getElementById('chart' + chartNum + 'EndDate');
        if (sInput) sInput.value = range.startDate;
        if (eInput) eInput.value = range.endDate;

        if (chartNum === 2) queryChart2Data(range.startDate, range.endDate);
        else if (chartNum === 3) queryChart3Data(range.startDate, range.endDate, val);
        else if (chartNum === 4) queryChart4Data(range.startDate, range.endDate);
        else if (chartNum === 7) queryChart7Data(range.startDate, range.endDate);
        else if (chartNum === 8) queryChart8Data(range.startDate, range.endDate);
        else if (chartNum === 9) queryChart9Data(range.startDate, range.endDate);
    }

    function getChartDateParams(chartNum, sOverride, eOverride) {
        const periodSel = document.getElementById('chart' + chartNum + 'PeriodFilter');
        const period = periodSel ? periodSel.value : 'all';
        let s = sOverride !== undefined ? sOverride : (document.getElementById('chart' + chartNum + 'StartDate') ? document.getElementById('chart' + chartNum + 'StartDate').value : '');
        let e = eOverride !== undefined ? eOverride : (document.getElementById('chart' + chartNum + 'EndDate') ? document.getElementById('chart' + chartNum + 'EndDate').value : '');
        if (period !== 'custom' && sOverride === undefined && eOverride === undefined) {
            const r = computeDateRangeFromPreset(period);
            s = r.startDate;
            e = r.endDate;
        }
        const params = new URLSearchParams();
        if (s) params.append('startDate', s);
        if (e) params.append('endDate', e);
        return params;
    }

    function queryChart2Data(sOverride, eOverride) {
        const params = getChartDateParams(2, sOverride, eOverride);
        fetch('${pageContext.request.contextPath}/api/payment-distribution?' + params.toString())
            .then(res => res.json())
            .then(data => renderChart2_PaymentMethod(data))
            .catch(err => console.error('Lỗi truy vấn Biểu đồ 2:', err));
    }

    function queryChart3Data(sOverride, eOverride, filterVal) {
        const params = getChartDateParams(3, sOverride, eOverride);
        params.append('filter', filterVal || 'all');
        fetch('${pageContext.request.contextPath}/api/order-status-data?' + params.toString())
            .then(res => res.json())
            .then(data => renderChart3_OrderStatus(data))
            .catch(err => console.error('Lỗi truy vấn Biểu đồ 3:', err));
    }

    function queryChart4Data(sOverride, eOverride) {
        const params = getChartDateParams(4, sOverride, eOverride);
        const limitSel = document.getElementById('chart4LimitFilter');
        params.append('limit', limitSel ? limitSel.value : '5');
        fetch('${pageContext.request.contextPath}/api/top-products?' + params.toString())
            .then(res => res.json())
            .then(data => renderChart4_TopProducts(data))
            .catch(err => console.error('Lỗi truy vấn Biểu đồ 4:', err));
    }

    function queryChart7Data(sOverride, eOverride) {
        const params = getChartDateParams(7, sOverride, eOverride);
        fetch('${pageContext.request.contextPath}/api/shipper-performance?' + params.toString())
            .then(res => res.json())
            .then(data => renderChart7_Shipper(data))
            .catch(err => console.error('Lỗi truy vấn Biểu đồ 7:', err));
    }

    function queryChart8Data(sOverride, eOverride) {
        const params = getChartDateParams(8, sOverride, eOverride);
        fetch('${pageContext.request.contextPath}/api/delivery-slots?' + params.toString())
            .then(res => res.json())
            .then(data => renderChart8_DeliverySlots(data))
            .catch(err => console.error('Lỗi truy vấn Biểu đồ 8:', err));
    }

    function queryChart9Data(sOverride, eOverride) {
        const params = getChartDateParams(9, sOverride, eOverride);
        fetch('${pageContext.request.contextPath}/api/customer-engagement?' + params.toString())
            .then(res => res.json())
            .then(data => {
                updateCustomerKpiCards(data);
                renderChart9_CustomerEngagement(data);
            })
            .catch(err => console.error('Lỗi truy vấn Biểu đồ 9:', err));
    }

    // =========================================================================
    // XỬ LÝ BỘ LỌC THỜI GIAN TỔNG QUAN & PHÍM TẮT NHANH (DATE PRESETS)
    // =========================================================================
    function selectQuickPreset(preset, label, btnEl) {
        // Highlight active preset button
        document.querySelectorAll('.preset-btn').forEach(btn => {
            btn.className = 'preset-btn px-2.5 py-1 rounded-lg bg-slate-100 hover:bg-primary/10 hover:text-primary text-slate-600 font-medium text-[11px] transition-colors';
        });
        const activeBtn = btnEl || document.querySelector('.preset-btn[data-preset="' + preset + '"]');
        if (activeBtn) {
            activeBtn.className = 'preset-btn px-2.5 py-1 rounded-lg bg-primary text-white font-bold text-[11px] transition-colors';
        }

        document.getElementById('activeFilterBadge').innerText = label;

        const range = computeDateRangeFromPreset(preset);
        const sDate = range.startDate;
        const eDate = range.endDate;
        let grouping = 'month';

        if (preset === 'today') {
            grouping = 'day';
            currentFilterType = 'today';
        } else if (preset === '7days') {
            grouping = 'day';
            currentFilterType = 'day';
        } else if (preset === '30days') {
            grouping = 'week';
            currentFilterType = 'week';
        } else if (preset === 'thisMonth') {
            grouping = 'day';
            currentFilterType = 'day';
        } else if (preset === 'quarter') {
            grouping = 'month';
            currentFilterType = 'month';
        } else if (preset === 'thisYear') {
            grouping = 'month';
            currentFilterType = 'month';
        } else {
            grouping = 'month';
            currentFilterType = 'all';
        }

        document.getElementById('dashboardStartDate').value = sDate;
        document.getElementById('dashboardEndDate').value = eDate;

        // Đồng bộ trạng thái dropdown kỳ của các biểu đồ con theo bộ lọc tổng quan
        document.querySelectorAll('.per-chart-period').forEach(sel => {
            if ([...sel.options].some(o => o.value === preset)) {
                sel.value = preset;
            }
        });
        [2, 3, 4, 7, 8, 9].forEach(num => {
            const box = document.getElementById('chart' + num + 'CustomDates');
            if (box) { box.classList.add('hidden'); box.classList.remove('flex'); }
        });

        const revSel = document.getElementById('revenueGroupingFilter');
        if (revSel) revSel.value = grouping;
        const trendSel = document.getElementById('orderTrendsGroupingFilter');
        if (trendSel) trendSel.value = grouping;

        loadAllDashboardData(sDate, eDate, currentFilterType);
    }

    function applyCustomDateRange() {
        const s = document.getElementById('dashboardStartDate').value;
        const e = document.getElementById('dashboardEndDate').value;

        if (s && e && s > e) {
            alert('Ngày bắt đầu không được lớn hơn ngày kết thúc!');
            return;
        }

        document.querySelectorAll('.preset-btn').forEach(btn => {
            btn.className = 'preset-btn px-2.5 py-1 rounded-lg bg-slate-100 hover:bg-primary/10 hover:text-primary text-slate-600 font-medium text-[11px] transition-colors';
        });
        document.getElementById('activeFilterBadge').innerText = (s && e) ? (s + ' đến ' + e) : 'Tùy chỉnh';
        loadAllDashboardData(s, e, (s || e) ? 'day' : 'all');
    }

    function resetDashboardFilter() {
        document.getElementById('dashboardStartDate').value = '';
        document.getElementById('dashboardEndDate').value = '';
        selectQuickPreset('all', 'Toàn thời gian (Tổng hợp)');
    }

    function changeRevenueGrouping(val) {
        const s = document.getElementById('chart1StartDate').value || currentStartDate;
        const e = document.getElementById('chart1EndDate').value || currentEndDate;

        const params = new URLSearchParams();
        if (s) params.append('startDate', s);
        if (e) params.append('endDate', e);
        params.append('filter', val || 'month');

        fetch('${pageContext.request.contextPath}/api/chart-data?' + params.toString())
            .then(res => res.json())
            .then(data => {
                if (data) renderChart1_RevenueBar(data);
            })
            .catch(err => console.error('Lỗi khi đổi nhóm Biểu đồ 1:', err));
    }

    // =========================================================================
    // XỬ LÝ TRUY VẤN TỪ NGÀY - ĐẾN NGÀY RIÊNG BIỆT CHO BIỂU ĐỒ 1
    // =========================================================================
    function queryChart1DateRange() {
        const s = document.getElementById('chart1StartDate').value;
        const e = document.getElementById('chart1EndDate').value;
        const grouping = document.getElementById('revenueGroupingFilter').value || 'day';

        if (!s && !e) {
            alert('Vui lòng chọn ngày bắt đầu hoặc ngày kết thúc để tra cứu Doanh thu!');
            return;
        }
        if (s && e && s > e) {
            alert('Ngày bắt đầu không được lớn hơn ngày kết thúc!');
            return;
        }

        const url = '${pageContext.request.contextPath}/api/chart-data?startDate=' + encodeURIComponent(s) + '&endDate=' + encodeURIComponent(e) + '&filter=' + encodeURIComponent(grouping);

        fetch(url)
            .then(res => res.json())
            .then(data => {
                if (data) {
                    renderChart1_RevenueBar(data);
                }
            })
            .catch(err => {
                console.error('Lỗi khi tra cứu Biểu đồ 1:', err);
                alert('Có lỗi xảy ra khi truy vấn dữ liệu Doanh thu!');
            });
    }

    function resetChart1DateRange() {
        document.getElementById('chart1StartDate').value = '';
        document.getElementById('chart1EndDate').value = '';
        const defaultGrp = (currentFilterType === 'all') ? 'month' : (currentFilterType || 'month');
        document.getElementById('revenueGroupingFilter').value = defaultGrp;
        changeRevenueGrouping(defaultGrp);
    }

    // =========================================================================
    // XỬ LÝ TRUY VẤN TỪ NGÀY - ĐẾN NGÀY & PHÂN NHÓM RIÊNG BIỆT CHO BIỂU ĐỒ 6
    // =========================================================================
    function queryChart6DateRange() {
        const s = document.getElementById('chart6StartDate').value;
        const e = document.getElementById('chart6EndDate').value;
        const grouping = document.getElementById('orderTrendsGroupingFilter').value || 'day';

        if (!s && !e) {
            alert('Vui lòng chọn ngày bắt đầu hoặc ngày kết thúc để tra cứu Xu hướng đơn hàng!');
            return;
        }
        if (s && e && s > e) {
            alert('Ngày bắt đầu không được lớn hơn ngày kết thúc!');
            return;
        }

        const params = new URLSearchParams();
        if (s) params.append('startDate', s);
        if (e) params.append('endDate', e);
        params.append('filter', grouping);

        fetch('${pageContext.request.contextPath}/api/order-trends?' + params.toString())
            .then(res => res.json())
            .then(data => {
                if (data) {
                    renderChart6_OrderTrends(data);
                }
            })
            .catch(err => {
                console.error('Lỗi khi tra cứu Biểu đồ 6:', err);
                alert('Có lỗi xảy ra khi truy vấn dữ liệu Xu hướng đơn hàng!');
            });
    }

    function changeOrderTrendsGrouping(val) {
        const s = document.getElementById('chart6StartDate').value;
        const e = document.getElementById('chart6EndDate').value;

        const params = new URLSearchParams();
        if (s) params.append('startDate', s);
        if (e) params.append('endDate', e);
        params.append('filter', val);

        fetch('${pageContext.request.contextPath}/api/order-trends?' + params.toString())
            .then(res => res.json())
            .then(data => {
                if (data) {
                    renderChart6_OrderTrends(data);
                }
            })
            .catch(err => {
                console.error('Lỗi khi đổi nhóm thời gian Biểu đồ 6:', err);
            });
    }

    function resetChart6DateRange() {
        document.getElementById('chart6StartDate').value = '';
        document.getElementById('chart6EndDate').value = '';
        document.getElementById('orderTrendsGroupingFilter').value = 'day';
        changeOrderTrendsGrouping('day');
    }

    // =========================================================================
    // MODAL DRILLDOWN DANH MỤC SẢN PHẨM
    // =========================================================================
    function openCategoryDrilldown() {
        const select = document.getElementById('categorySelectFilter');
        const catId = select.value;
        const catName = select.options[select.selectedIndex].text;

        document.getElementById('drilldownCategoryTitle').innerText = 'Danh mục: ' + catName;
        document.getElementById('drilldownProductTbody').innerHTML = '<tr><td colspan="6" class="py-8 text-center text-slate-400">Đang tải sản phẩm...</td></tr>';
        document.getElementById('categoryDrilldownModal').classList.remove('hidden');

        fetch('${pageContext.request.contextPath}/api/category-products?categoryId=' + catId)
            .then(res => res.json())
            .then(products => {
                currentDrilldownProducts = products;
                renderDrilldownTable(products);
            })
            .catch(err => {
                console.error(err);
                document.getElementById('drilldownProductTbody').innerHTML = '<tr><td colspan="6" class="py-8 text-center text-red-500">Lỗi khi tải dữ liệu</td></tr>';
            });
    }

    function renderDrilldownTable(products) {
        document.getElementById('drilldownTotalBadge').innerText = products.length + ' sản phẩm';
        const tbody = document.getElementById('drilldownProductTbody');

        if (!products || products.length === 0) {
            tbody.innerHTML = '<tr><td colspan="6" class="py-8 text-center text-slate-400">Không có sản phẩm nào trong danh mục này</td></tr>';
            return;
        }

        let html = '';
        products.forEach(p => {
            const formattedPrice = currencyFmt.format(p.price);
            const imgHtml = p.imageUrl ? '<img src="' + p.imageUrl + '" class="w-9 h-9 object-cover rounded-lg border">' : '<svg class="w-6 h-6 text-slate-300" fill="none" stroke="currentColor" viewBox="0 0 24 24"><path stroke-linecap="round" stroke-linejoin="round" stroke-width="1.5" d="M4 16l4.586-4.586a2 2 0 012.828 0L16 16m-2-2l1.586-1.586a2 2 0 012.828 0L20 14m-6-6h.01M6 20h12a2 2 0 002-2V6a2 2 0 00-2-2H6a2 2 0 00-2 2v12a2 2 0 002 2z"/></svg>';
            const stockBadge = p.stock > 5 ? '<span class="px-2 py-0.5 bg-green-100 text-green-700 rounded-full font-bold">' + p.stock + '</span>' : (p.stock > 0 ? '<span class="px-2 py-0.5 bg-amber-100 text-amber-700 rounded-full font-bold">' + p.stock + ' (Sắp hết)</span>' : '<span class="px-2 py-0.5 bg-red-100 text-red-600 rounded-full font-bold">Hết hàng</span>');
            const statusBadge = p.status ? '<span class="text-green-600 font-bold">Đang bán</span>' : '<span class="text-slate-400">Ẩn</span>';

            html += '<tr class="hover:bg-slate-50 transition-colors">' +
                '<td class="py-2.5 px-4 font-mono text-slate-500">#PRD-' + p.id + '</td>' +
                '<td class="py-2.5 px-4">' + imgHtml + '</td>' +
                '<td class="py-2.5 px-4 font-bold text-slate-800">' + p.name + '</td>' +
                '<td class="py-2.5 px-4 font-bold text-primary">' + formattedPrice + '</td>' +
                '<td class="py-2.5 px-4 text-center">' + stockBadge + '</td>' +
                '<td class="py-2.5 px-4 text-center">' + statusBadge + '</td>' +
                '</tr>';
        });
        tbody.innerHTML = html;
    }

    function filterDrilldownProducts(keyword) {
        if (!keyword) {
            renderDrilldownTable(currentDrilldownProducts);
            return;
        }
        const kw = keyword.toLowerCase();
        const filtered = currentDrilldownProducts.filter(p => p.name.toLowerCase().includes(kw) || String(p.id).includes(kw));
        renderDrilldownTable(filtered);
    }

    function closeCategoryDrilldown() {
        document.getElementById('categoryDrilldownModal').classList.add('hidden');
    }

    // =========================================================================
    // THỐNG KÊ KHÁCH HÀNG & MỨC ĐỘ SỬ DỤNG WEB (BIỂU ĐỒ 9)
    // =========================================================================
    function updateCustomerKpiCards(metrics) {
        if (!metrics) return;
        const totEl = document.getElementById('kpiCustomerTotal');
        const actEl = document.getElementById('kpiCustomerActive');
        const buyEl = document.getElementById('kpiActiveBuyers');
        const convEl = document.getElementById('kpiConversionRate');
        const loyEl = document.getElementById('kpiLoyalBuyers');
        const retEl = document.getElementById('kpiRetentionRate');
        const ptsEl = document.getElementById('kpiTotalCustomerPoints');
        const ggEl = document.getElementById('kpiGoogleUsers');

        if (totEl && metrics.totalCustomers !== undefined) totEl.innerText = metrics.totalCustomers;
        if (actEl && metrics.activeCount !== undefined) actEl.innerText = metrics.activeCount;
        if (buyEl && metrics.totalBuyers !== undefined) buyEl.innerText = metrics.totalBuyers;
        if (convEl && metrics.conversionRate !== undefined) convEl.innerText = metrics.conversionRate + '%';
        if (loyEl && metrics.loyalBuyers !== undefined) loyEl.innerText = metrics.loyalBuyers;
        if (retEl && metrics.retentionRate !== undefined) retEl.innerText = metrics.retentionRate + '%';
        if (ptsEl && metrics.totalPoints !== undefined) ptsEl.innerText = new Intl.NumberFormat('vi-VN').format(metrics.totalPoints) + ' pts';
        if (ggEl && metrics.googleCount !== undefined) ggEl.innerText = metrics.googleCount;
    }

    // BIỂU ĐỒ 9: PHÂN KHÚC KHÁCH HÀNG & MỨC ĐỘ SỬ DỤNG WEB (HỖ TRỢ 2 CHẾ ĐỘ PHÂN TÍCH)
    function renderChart9_CustomerEngagement(data) {
        if (!data) return;
        lastChart9Data = data;
        const canvas = document.getElementById('customerEngagementChart');
        if (!canvas) return;
        const ctx = canvas.getContext('2d');
        if (chart9_engagement) chart9_engagement.destroy();

        const modeSel = document.getElementById('chart9ModeFilter');
        const mode = modeSel ? modeSel.value : 'purchase';

        const loyal = data.loyalBuyers || 0;
        const firstTime = data.firstTimeBuyers || 0;
        const prospects = data.prospectsNoOrder || 0;
        const locked = data.lockedCount || 0;
        const localCnt = data.localCount || 0;
        const googleCnt = data.googleCount || 0;
        const activeCnt = data.activeCount || 0;

        let segmentData;
        let segmentLabels;
        let segmentColors;

        if (mode === 'account') {
            segmentData = [localCnt, googleCnt, locked];
            segmentLabels = ['Đăng ký tài khoản Web (Local)', 'Liên kết Google OAuth', 'Tài khoản đang tạm khóa'];
            segmentColors = ['#3b82f6', '#f59e0b', '#ef4444'];
        } else {
            segmentData = [loyal, firstTime, prospects, locked];
            segmentLabels = ['Khách trung thành (>= 2 đơn)', 'Khách mua lần đầu (1 đơn)', 'Chưa phát sinh đơn trong kỳ', 'Tài khoản tạm khóa'];
            segmentColors = ['#10b981', '#3b82f6', '#f59e0b', '#ef4444'];
        }

        const total = segmentData.reduce((a, b) => a + b, 0) || 1;

        chart9_engagement = new Chart(ctx, {
            type: 'doughnut',
            data: {
                labels: segmentLabels,
                datasets: [{
                    data: segmentData,
                    backgroundColor: segmentColors,
                    borderWidth: 2,
                    borderColor: '#ffffff',
                    hoverOffset: 6
                }]
            },
            options: {
                responsive: true,
                maintainAspectRatio: false,
                cutout: '65%',
                plugins: {
                    legend: { display: false },
                    tooltip: {
                        callbacks: {
                            label: function(c) {
                                const val = c.raw || 0;
                                const pct = Math.round((val / total * 100) * 10) / 10;
                                return ' ' + c.label + ': ' + val + ' khách (' + pct + '%)';
                            }
                        }
                    }
                }
            }
        });

        // Dynamic Legend + Summary
        const legendEl = document.getElementById('customerEngagementLegend');
        if (legendEl) {
            let html = '<div class="grid grid-cols-3 gap-2 mb-2 text-[11px]">' +
                '<div class="p-2 rounded-xl bg-emerald-50/70 border border-emerald-200/70 text-center">Hoạt động: <strong class="text-emerald-700">' + activeCnt + '</strong></div>' +
                '<div class="p-2 rounded-xl bg-blue-50/70 border border-blue-200/70 text-center">Tài khoản Web: <strong class="text-blue-700">' + localCnt + '</strong></div>' +
                '<div class="p-2 rounded-xl bg-amber-50/70 border border-amber-200/70 text-center">Google OAuth: <strong class="text-amber-700">' + googleCnt + '</strong></div>' +
                '</div>';
            segmentLabels.forEach((label, idx) => {
                const count = segmentData[idx];
                const pct = Math.round((count / total * 100) * 10) / 10;
                html += '<div class="flex items-center justify-between py-2.5 px-3.5 rounded-xl bg-slate-50/80 border border-slate-100 hover:bg-slate-50 transition-colors">' +
                    '<div class="flex items-center gap-2.5">' +
                        '<span class="w-3.5 h-3.5 rounded-full flex-shrink-0 shadow-xs" style="background-color: ' + segmentColors[idx] + '"></span>' +
                        '<span class="text-slate-700 font-semibold text-xs">' + label + '</span>' +
                    '</div>' +
                    '<div class="flex items-center gap-3">' +
                        '<span class="font-black text-slate-800 text-sm">' + count + ' khách</span>' +
                        '<span class="text-xs font-bold text-slate-500 bg-white border border-slate-200 px-2 py-0.5 rounded-lg">' + pct + '%</span>' +
                    '</div>' +
                '</div>';
            });
            legendEl.innerHTML = html;
        }
    }

    // =========================================================================
    // TRỢ LÝ CỐ VẤN KINH DOANH AI (FRUITABLES BI COPILOT)
    // =========================================================================
    let rawLastAIReport = '';

    function renderMarkdownToHtml(md) {
        if (!md) return '';
        let html = '';
        try {
            if (typeof marked !== 'undefined' && marked.parse) {
                html = marked.parse(md, { breaks: true, gfm: true });
            } else {
                html = md
                    .replace(/&/g, '&amp;')
                    .replace(/</g, '&lt;')
                    .replace(/>/g, '&gt;')
                    .replace(/^### (.*$)/gim, '<h4 class="text-emerald-400 font-bold text-sm mt-3 mb-1 flex items-center gap-1.5"><span class="w-1.5 h-1.5 bg-emerald-400 rounded-full"></span>$1</h4>')
                    .replace(/^## (.*$)/gim, '<h3 class="text-white font-black text-base mt-4 mb-2 pb-1 border-b border-slate-700/60">$1</h3>')
                    .replace(/^# (.*$)/gim, '<h2 class="text-emerald-300 font-black text-lg mt-4 mb-2">$1</h2>')
                    .replace(/\*\*(.*?)\*\*/gim, '<strong class="text-white font-bold">$1</strong>')
                    .replace(/\*(.*?)\*/gim, '<em class="text-slate-300 italic">$1</em>')
                    .replace(/^\s*[-*+]\s+(.*$)/gim, '<li class="ml-4 list-disc text-slate-200 py-0.5">$1</li>')
                    .replace(/^\s*(\d+)\.\s+(.*$)/gim, '<li class="ml-4 list-decimal text-slate-200 py-0.5"><span class="font-semibold text-emerald-300">$1.</span> $2</li>')
                    .replace(/\n\n+/g, '<div class="h-2"></div>')
                    .replace(/\n/g, '<br>');
            }
        } catch (e) {
            console.error("Lỗi parse markdown:", e);
            html = md.replace(/\n/g, '<br>');
        }

        // Tự động đóng gói cảnh báo (⚠️, 🚨) và đề xuất chiến lược (💡, 🚀) vào Alert Card trực quan
        html = html.replace(/<blockquote>([\s\S]*?)<\/blockquote>/gi, function(match, inner) {
            const lower = inner.toLowerCase();
            if (inner.includes('⚠️') || inner.includes('🚨') || lower.includes('cảnh báo') || lower.includes('rủi ro')) {
                return '<div class="ai-callout-warning my-3">' + inner + '</div>';
            }
            if (inner.includes('💡') || inner.includes('🚀') || lower.includes('khuyến nghị') || lower.includes('giải pháp') || lower.includes('chiến lược')) {
                return '<div class="ai-callout-recommend my-3">' + inner + '</div>';
            }
            return match;
        });

        // Bọc table trong overflow container để hỗ trợ vuốt mượt mà
        html = html.replace(/<table>([\s\S]*?)<\/table>/gi, '<div class="overflow-x-auto my-3 rounded-xl border border-slate-700/80 shadow-md"><table>$1</table></div>');

        return html;
    }

    function requestAIExecutiveReport(forceRefresh) {
        const reportCard = document.getElementById('aiReportCard');
        const reportContent = document.getElementById('aiReportContent');
        const updatedTimeEl = document.getElementById('aiReportUpdatedTime');
        const btn = document.getElementById('btnGenerateAIReport');

        if (!reportCard || !reportContent) return;

        reportCard.classList.remove('hidden');
        reportContent.innerHTML = `
            <div class="py-8 flex flex-col items-center justify-center gap-3 text-emerald-400">
                <svg class="w-8 h-8 animate-spin"><use href="#icon-spinner"/></svg>
                <span class="text-xs font-medium text-slate-300 animate-pulse">AI đang tổng hợp các chỉ số KPI, đối soát doanh thu & lập báo cáo cố vấn...</span>
            </div>
        `;
        if (btn) btn.disabled = true;

        const url = '${pageContext.request.contextPath}/api/admin/ai-assistant?action=executive_report' + (forceRefresh ? '&refresh=true' : '');

        fetch(url, { method: 'GET' })
            .then(res => res.json())
            .then(data => {
                if (btn) btn.disabled = false;
                if (data.status === 'success' || data.success) {
                    rawLastAIReport = data.report || data.response || '';
                    reportContent.innerHTML = renderMarkdownToHtml(rawLastAIReport);
                    if (updatedTimeEl) {
                        const nowStr = new Date().toLocaleTimeString('vi-VN', { hour: '2-digit', minute: '2-digit', second: '2-digit' });
                        updatedTimeEl.innerText = (data.cached ? 'Bộ nhớ đệm (' : 'Mới nhất lúc (') + nowStr + ')';
                    }
                } else {
                    reportContent.innerHTML = '<div class="p-3 bg-red-950/40 border border-red-800 rounded-xl text-red-400 text-xs">⚠️ Lỗi: ' + (data.message || 'Không thể tạo báo cáo') + '</div>';
                }
            })
            .catch(err => {
                if (btn) btn.disabled = false;
                reportContent.innerHTML = '<div class="p-3 bg-red-950/40 border border-red-800 rounded-xl text-red-400 text-xs">⚠️ Không thể kết nối tới máy chủ AI: ' + err.message + '</div>';
            });
    }

    function askAICopilot(query) {
        const inputEl = document.getElementById('adminAICustomQuery');
        if (inputEl) inputEl.value = query;
        submitCustomAIQuery();
    }

    function submitCustomAIQuery() {
        const inputEl = document.getElementById('adminAICustomQuery');
        if (!inputEl) return;
        const query = inputEl.value.trim();
        if (!query) return;

        const reportCard = document.getElementById('aiReportCard');
        const reportContent = document.getElementById('aiReportContent');
        const updatedTimeEl = document.getElementById('aiReportUpdatedTime');

        if (!reportCard || !reportContent) return;
        reportCard.classList.remove('hidden');
        reportContent.innerHTML = `
            <div class="py-6 flex flex-col items-center justify-center gap-3 text-emerald-400">
                <svg class="w-8 h-8 animate-spin"><use href="#icon-spinner"/></svg>
                <div class="text-center">
                    <p class="text-xs font-bold text-white mb-1">"` + query + `" - Đang phân tích...</p>
                    <span class="text-[11px] text-slate-400">đang tính toán phương án và đề xuất giải pháp...</span>
                </div>
            </div>
        `;

        fetch('${pageContext.request.contextPath}/api/admin/ai-assistant', {
            method: 'POST',
            headers: { 'Content-Type': 'application/x-www-form-urlencoded;charset=UTF-8' },
            body: 'action=admin_copilot&query=' + encodeURIComponent(query)
        })
        .then(res => res.json())
        .then(data => {
            if (data.status === 'success' || data.success) {
                rawLastAIReport = data.response || data.report || '';
                reportContent.innerHTML = `
                    <div class="mb-3 p-2.5 rounded-lg bg-slate-900/90 border border-slate-800 text-xs flex items-start gap-2">
                        <svg class="w-4 h-4 text-emerald-400 flex-shrink-0 mt-0.5"><use href="#icon-robot"/></svg>
                        <div>
                            <span class="text-slate-400 text-[10px] uppercase font-bold tracking-wider">Câu hỏi quản trị:</span>
                            <p class="text-slate-100 font-semibold">` + query + `</p>
                        </div>
                    </div>
                ` + renderMarkdownToHtml(rawLastAIReport);
                if (updatedTimeEl) {
                    updatedTimeEl.innerText = 'Phản hồi lúc ' + new Date().toLocaleTimeString('vi-VN');
                }
            } else {
                reportContent.innerHTML = '<div class="p-3 bg-red-950/40 border border-red-800 rounded-xl text-red-400 text-xs">⚠️ Lỗi: ' + (data.message || 'Không thể xử lý câu hỏi') + '</div>';
            }
        })
        .catch(err => {
            reportContent.innerHTML = '<div class="p-3 bg-red-950/40 border border-red-800 rounded-xl text-red-400 text-xs">⚠️ Lỗi kết nối: ' + err.message + '</div>';
        });
    }

    function copyAIReport() {
        if (!rawLastAIReport) {
            alert('Chưa có nội dung báo cáo để sao chép!');
            return;
        }
        navigator.clipboard.writeText(rawLastAIReport).then(() => {
            alert('Đã sao chép nội dung báo cáo AI vào bộ nhớ tạm!');
        }).catch(() => {
            alert('Không thể sao chép tự động, vui lòng chọn văn bản thủ công.');
        });
    }

    // TẢI BAN ĐẦU KHI VÀO TRANG (Mặc định hiển thị Toàn thời gian để đầy đủ dữ liệu thống kê)
    document.addEventListener('DOMContentLoaded', function() {
        selectQuickPreset('all', 'Toàn thời gian (Tổng hợp)');
    });
</script>

</body>
</html>