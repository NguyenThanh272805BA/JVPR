package vn.edu.eaut.fruitables.model.dto;

public class ProductReviewSummaryDTO {
    private Long productId;
    private String productName;
    private String productImage;
    private String categoryName;
    private int totalReviews;
    private double avgRating;
    private int star5Count;
    private int star4Count;
    private int star3Count;
    private int star2Count;
    private int star1Count;
    private int positiveCount;
    private int neutralCount;
    private int negativeCount;
    private int claimCount;
    private String qualityStatus; // EXCELLENT, GOOD, WARNING, CRITICAL_CHECK
    private String qualityBadgeLabel;
    private String praisedKeywords;
    private String complainedKeywords;
    private String autoInsightSummary;
    private String adminActionRecommendation;

    public ProductReviewSummaryDTO() {}

    public Long getProductId() { return productId; }
    public void setProductId(Long productId) { this.productId = productId; }

    public String getProductName() { return productName; }
    public void setProductName(String productName) { this.productName = productName; }

    public String getProductImage() { return productImage; }
    public void setProductImage(String productImage) { this.productImage = productImage; }

    public String getCategoryName() { return categoryName; }
    public void setCategoryName(String categoryName) { this.categoryName = categoryName; }

    public int getTotalReviews() { return totalReviews; }
    public void setTotalReviews(int totalReviews) { this.totalReviews = totalReviews; }

    public double getAvgRating() { return avgRating; }
    public void setAvgRating(double avgRating) { this.avgRating = avgRating; }

    public int getStar5Count() { return star5Count; }
    public void setStar5Count(int star5Count) { this.star5Count = star5Count; }

    public int getStar4Count() { return star4Count; }
    public void setStar4Count(int star4Count) { this.star4Count = star4Count; }

    public int getStar3Count() { return star3Count; }
    public void setStar3Count(int star3Count) { this.star3Count = star3Count; }

    public int getStar2Count() { return star2Count; }
    public void setStar2Count(int star2Count) { this.star2Count = star2Count; }

    public int getStar1Count() { return star1Count; }
    public void setStar1Count(int star1Count) { this.star1Count = star1Count; }

    public int getPositiveCount() { return positiveCount; }
    public void setPositiveCount(int positiveCount) { this.positiveCount = positiveCount; }

    public int getNeutralCount() { return neutralCount; }
    public void setNeutralCount(int neutralCount) { this.neutralCount = neutralCount; }

    public int getNegativeCount() { return negativeCount; }
    public void setNegativeCount(int negativeCount) { this.negativeCount = negativeCount; }

    public int getClaimCount() { return claimCount; }
    public void setClaimCount(int claimCount) { this.claimCount = claimCount; }

    public String getQualityStatus() { return qualityStatus; }
    public void setQualityStatus(String qualityStatus) { this.qualityStatus = qualityStatus; }

    public String getQualityBadgeLabel() { return qualityBadgeLabel; }
    public void setQualityBadgeLabel(String qualityBadgeLabel) { this.qualityBadgeLabel = qualityBadgeLabel; }

    public String getPraisedKeywords() { return praisedKeywords; }
    public void setPraisedKeywords(String praisedKeywords) { this.praisedKeywords = praisedKeywords; }

    public String getComplainedKeywords() { return complainedKeywords; }
    public void setComplainedKeywords(String complainedKeywords) { this.complainedKeywords = complainedKeywords; }

    public String getAutoInsightSummary() { return autoInsightSummary; }
    public void setAutoInsightSummary(String autoInsightSummary) { this.autoInsightSummary = autoInsightSummary; }

    public String getAdminActionRecommendation() { return adminActionRecommendation; }
    public void setAdminActionRecommendation(String adminActionRecommendation) { this.adminActionRecommendation = adminActionRecommendation; }

    public int getPositiveRate() {
        if (totalReviews <= 0) return 0;
        return (int) Math.round((positiveCount * 100.0) / totalReviews);
    }

    public int getNegativeRate() {
        if (totalReviews <= 0) return 0;
        return (int) Math.round((negativeCount * 100.0) / totalReviews);
    }

    public int getNeutralRate() {
        if (totalReviews <= 0) return 0;
        return Math.max(0, 100 - getPositiveRate() - getNegativeRate());
    }
}
