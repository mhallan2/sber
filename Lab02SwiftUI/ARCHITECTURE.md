# ``Lab01UIKit

Код сгруппирован по роли. В приложении 19 Swift-файлов.

| Папка | Назначение |
| --- | --- |
| App | Запуск приложения и создание экранов |
| Controllers | Управление экранами и связывание событий |
| ViewModels | Состояние загрузки и обработка данных ленты |
| Views | Вёрстка, секции, карточки и визуальные эффекты |
| Services | Авторизация, очистка данных, сетевые запросы |
| Storage | Чтение и запись локальных данных |
| Models | Структуры User, Post и FeedContent |
| Shared | Диалог выхода и общие размеры |
| Resources | Тексты интерфейса |

## Запуск

AppLifecycle → AppCoordinator → AuthViewController.
После успешного входа координатор открывает LoadingViewController.
После получения FeedContent координатор открывает FeedViewController.

Координатор создаёт сервисы и передаёт зависимости через init.
Контроллеры сообщают о событиях через замыкания onAuthenticated, onLoaded, onLogout.

## Соответствие экранов

| Контроллер | Модель экрана | Представления |
| --- | --- | --- |
| Controllers/AuthViewController.swift | Обращается напрямую к AuthService | Views/AuthView.swift |
| Controllers/LoadingViewController.swift | ViewModels/LoadingViewModel.swift | Views/LoadingView.swift |
| Controllers/FeedViewController.swift | ViewModels/FeedViewModel.swift | Views/FeedTopBarView.swift, FeedSections.swift, SectionCards.swift |

AuthView.swift также содержит FlashOverlay, используемый контроллером авторизации.
LoadingView.swift объединяет индикатор и отображение ошибки.
LoadingViewModel.swift также содержит преобразование ошибок в текст и значок.
SectionCards.swift объединяет обе карточки и заголовок секции.
FeedSections.swift объединяет настройку layout и data source одной коллекции
с секциями horizontal и vertical.

## Движение данных

- Авторизация обращается к Services/Account.swift, который использует Storage/LocalStorage.swift.
- Модель загрузки запрашивает Services/FeedRepository.swift, который возвращает Models/Models.swift — FeedContent.
- Модель ленты фильтрует и сортирует данные, сохраняет лайки и сортировку через LocalStorage.
- Контроллер ленты связывает события панели с моделью, а уведомления модели — с обновлением FeedSections.
- FeedSections читает данные модели и передаёт готовые строки и действия карточкам.
- Shared/LogoutPresenter.swift показывает диалог выхода и вызывает SessionCleaner при удалении данных.

Тексты находятся в Resources/L10n.swift. Общие размеры находятся в Shared/Theme.swift.
