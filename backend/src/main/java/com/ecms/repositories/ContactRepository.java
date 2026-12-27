package com.ecms.repositories;

import com.ecms.models.Contact;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import java.util.List;

public interface ContactRepository extends JpaRepository<Contact, Long> {

    List<Contact> findTop5ByOrderByCreatedAtDesc();

    List<Contact> findByCategoryIdOrderByNameAsc(Long categoryId);

    long countByCategoryId(Long categoryId);

    @Query("""
        SELECT c FROM Contact c
        WHERE (:categoryId IS NULL OR c.category.id = :categoryId)
          AND (
            :query IS NULL OR :query = ''
            OR LOWER(c.name) LIKE LOWER(CONCAT('%', :query, '%'))
            OR LOWER(c.phoneNumber) LIKE LOWER(CONCAT('%', :query, '%'))
            OR LOWER(COALESCE(c.altPhoneNumber, '')) LIKE LOWER(CONCAT('%', :query, '%'))
            OR LOWER(c.relationship) LIKE LOWER(CONCAT('%', :query, '%'))
            OR LOWER(COALESCE(c.address, '')) LIKE LOWER(CONCAT('%', :query, '%'))
            OR LOWER(COALESCE(c.description, '')) LIKE LOWER(CONCAT('%', :query, '%'))
            OR LOWER(c.category.name) LIKE LOWER(CONCAT('%', :query, '%'))
          )
        ORDER BY c.favorite DESC, LOWER(c.name) ASC
    """)
    List<Contact> search(@Param("query") String query, @Param("categoryId") Long categoryId);

    @Query("""
        SELECT c.category.id, c.category.name, c.category.colorHex, c.category.iconName, COUNT(c.id)
        FROM Contact c
        GROUP BY c.category.id, c.category.name, c.category.colorHex, c.category.iconName
        ORDER BY COUNT(c.id) DESC, c.category.name ASC
    """)
    List<Object[]> countGroupedByCategory();

    boolean existsByNameIgnoreCaseAndPhoneNumber(String name, String phoneNumber);
}
