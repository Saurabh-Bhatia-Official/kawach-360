package com.ecms.repositories;

import com.ecms.models.AppSetting;
import org.springframework.data.jpa.repository.JpaRepository;
import java.util.List;

public interface AppSettingRepository extends JpaRepository<AppSetting, String> {
    List<AppSetting> findAllByOrderBySettingKeyAsc();
}
