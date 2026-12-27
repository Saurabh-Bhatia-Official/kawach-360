package com.ecms.services;

import com.ecms.dto.DashboardSummaryResponse;
import com.ecms.repositories.CallHistoryRepository;
import com.ecms.repositories.ContactCategoryRepository;
import com.ecms.repositories.ContactRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import java.util.List;

@Service
public class DashboardService {

    private final ContactRepository contactRepository;
    private final ContactCategoryRepository categoryRepository;
    private final CallHistoryRepository callHistoryRepository;
    private final ContactService contactService;
    private final CallHistoryService callHistoryService;

    public DashboardService(
            ContactRepository contactRepository,
            ContactCategoryRepository categoryRepository,
            CallHistoryRepository callHistoryRepository,
            ContactService contactService,
            CallHistoryService callHistoryService) {
        this.contactRepository = contactRepository;
        this.categoryRepository = categoryRepository;
        this.callHistoryRepository = callHistoryRepository;
        this.contactService = contactService;
        this.callHistoryService = callHistoryService;
    }

    @Transactional(readOnly = true)
    public DashboardSummaryResponse getSummary() {
        List<DashboardSummaryResponse.CategorySummaryItem> summary = contactRepository.countGroupedByCategory()
                .stream()
                .map(row -> new DashboardSummaryResponse.CategorySummaryItem(
                        (Long) row[0],
                        (String) row[1],
                        (String) row[2],
                        (String) row[3],
                        (Long) row[4]
                ))
                .toList();

        return new DashboardSummaryResponse(
                contactRepository.count(),
                categoryRepository.count(),
                callHistoryRepository.count(),
                summary,
                contactService.getRecentlyAdded(),
                callHistoryService.getRecentlyCalled()
        );
    }
}
