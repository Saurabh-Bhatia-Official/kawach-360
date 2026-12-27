package com.ecms.repositories;

import com.ecms.models.CallHistory;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import java.util.List;

public interface CallHistoryRepository extends JpaRepository<CallHistory, Long> {

    List<CallHistory> findAllByOrderByCalledAtDesc();

    List<CallHistory> findTop5ByOrderByCalledAtDesc();

    List<CallHistory> findByContactIdOrderByCalledAtDesc(Long contactId);

    @Query("""
        SELECT h FROM CallHistory h
        WHERE (:query IS NULL OR :query = ''
            OR LOWER(h.contactNameSnapshot) LIKE LOWER(CONCAT('%', :query, '%'))
            OR LOWER(h.phoneNumber) LIKE LOWER(CONCAT('%', :query, '%'))
            OR LOWER(COALESCE(h.notes, '')) LIKE LOWER(CONCAT('%', :query, '%')))
        ORDER BY h.calledAt DESC
    """)
    List<CallHistory> search(@Param("query") String query);
}
