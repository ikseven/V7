#ifndef MEDICINELISTMODEL_H
#define MEDICINELISTMODEL_H

#include <QAbstractListModel>
#include <QVariantList>
#include <QDate>

/**
 * @brief 药品列表模型
 *
 * 用于在 QML 中展示药品列表，支持搜索过滤
 */
class MedicineListModel : public QAbstractListModel
{
    Q_OBJECT

public:
    enum MedicineRoles {
        IdRole = Qt::UserRole + 1,
        BarcodeRole,
        NameRole,
        ExpiryDateRole,
        QuantityRole,
        DaysUntilExpiryRole,
        IsLowStockRole,
        SymptomsRole
    };

    explicit MedicineListModel(QObject *parent = nullptr);
    ~MedicineListModel();

    // QAbstractListModel 接口
    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant data(const QModelIndex &index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

    /**
     * @brief 设置药品数据
     * @param medicines 药品列表
     */
    Q_INVOKABLE void setMedicines(const QVariantList &medicines);

    /**
     * @brief 根据索引获取药品信息
     * @param index 索引
     * @return 药品信息
     */
    Q_INVOKABLE QVariantMap get(int index) const;

    /**
     * @brief 清空列表
     */
    Q_INVOKABLE void clear();

private:
    QVariantList m_medicines;
};

#endif // MEDICINELISTMODEL_H
