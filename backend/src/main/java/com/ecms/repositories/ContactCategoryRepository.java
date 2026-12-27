package com.ecms.repositories;

import com.ecms.models.ContactCategory;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.Optional;

public interface ContactCategoryRepository extends JpaRepository<ContactCategory, Long> {
    Optional<ContactCategory> findByNameIgnoreCase(String name);
    boolean existsByNameIgnoreCase(String name);
}
