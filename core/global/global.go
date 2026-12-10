package global

import (
	"os"
	"strings"

	"github.com/1Panel-dev/1Panel/core/init/auth"
	"github.com/1Panel-dev/1Panel/core/init/session/psession"
	"github.com/go-playground/validator/v10"
	"github.com/nicksnyder/go-i18n/v2/i18n"
	"github.com/robfig/cron/v3"
	"github.com/sirupsen/logrus"
	"github.com/spf13/viper"
	"gorm.io/gorm"
)

var (
	DB      *gorm.DB
	AlertDB *gorm.DB
	TaskDB  *gorm.DB
	AgentDB *gorm.DB
	LOG     *logrus.Logger
	CONF    ServerConfig
	VALID   *validator.Validate
	SESSION *psession.PSession
	Viper   *viper.Viper

	I18n       *i18n.Localizer
	I18nForCmd *i18n.Localizer

	Cron *cron.Cron

	ScriptSyncJobID cron.EntryID

	IPTracker *auth.IPTracker
)

type DBOption func(*gorm.DB) *gorm.DB

// envOr mengembalikan nilai environment bila di-set, selain itu fallback.
// URL resource NyalaPanel dapat dialihkan ke mirror sendiri tanpa rebuild
// (FR-UPD-01, AGENTS.md aturan #6).
func envOr(key, fallback string) string {
	if v := strings.TrimSpace(os.Getenv(key)); v != "" {
		return v
	}
	return fallback
}

func RepoURL() string {
	if CONF.Base.IsEnterprise {
		return envOr("NYALA_REPO_URL", "https://resource.fit2cloud.com/nyala/package/enterprise")
	}
	if CONF.Base.Edition != "intl" {
		return envOr("NYALA_REPO_URL", "https://resource.fit2cloud.com/nyala/package/v2")
	}
	return envOr("NYALA_REPO_URL", "https://resource.1panel.pro/v2")
}
func ResourceURL() string {
	if CONF.Base.IsEnterprise {
		return envOr("NYALA_RESOURCE_URL", "https://resource.fit2cloud.com/nyala/resource/v2")
	}
	if CONF.Base.Edition != "intl" {
		return envOr("NYALA_RESOURCE_URL", "https://resource.fit2cloud.com/nyala/resource/v2")
	}
	return envOr("NYALA_RESOURCE_URL", "https://resource.1panel.pro/v2/resource")
}
func AppRepoURL() string {
	if CONF.Base.IsEnterprise {
		return envOr("NYALA_APPSTORE_URL", "https://apps-assets.fit2cloud.com")
	}
	if CONF.Base.Edition != "intl" {
		return envOr("NYALA_APPSTORE_URL", "https://apps-assets.fit2cloud.com")
	}
	return envOr("NYALA_APPSTORE_URL", "https://apps.1panel.pro")
}
