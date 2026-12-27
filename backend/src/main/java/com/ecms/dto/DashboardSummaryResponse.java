package com.ecms.dto;

import java.util.List;

public record DashboardSummaryResponse(
        long totalContacts,
        long totalCategories,
        long totalCalls,
        List<CategorySummaryItem> categorySummary,
        List<ContactResponse> recentlyAddedContacts,
        List<CallHistoryResponse> recentlyCalledContacts
) {
    public record CategorySummaryItem(
            Long categoryId,
            String categoryName,
            String colorHex,
            String iconName,
            long count
    ) {}
}
