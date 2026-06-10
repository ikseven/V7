#include "MedicineListModel.h"

MedicineListModel::MedicineListModel(QObject *parent)
    : QAbstractListModel(parent)
{
}

MedicineListModel::~MedicineListModel()
{
}

int MedicineListModel::rowCount(const QModelIndex &parent) const
{
    Q_UNUSED(parent);
    return m_medicines.size();
}

QVariant MedicineListModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() >= m_medicines.size()) {
        return QVariant();
    }

    QVariantMap medicine = m_medicines[index.row()].toMap();

    switch (role) {
    case IdRole:
        return medicine["id"];
    case BarcodeRole:
        return medicine["barcode"];
    case NameRole:
        return medicine["name"];
    case ExpiryDateRole:
        return medicine["expiryDate"];
    case QuantityRole:
        return medicine["quantity"];
    case DaysUntilExpiryRole:
        return medicine["daysUntilExpiry"];
    case IsLowStockRole:
        return medicine["isLowStock"];
    case SymptomsRole:
        return medicine["symptoms"];
    default:
        return QVariant();
    }
}

QHash<int, QByteArray> MedicineListModel::roleNames() const
{
    QHash<int, QByteArray> roles;
    roles[IdRole] = "id";
    roles[BarcodeRole] = "barcode";
    roles[NameRole] = "name";
    roles[ExpiryDateRole] = "expiryDate";
    roles[QuantityRole] = "quantity";
    roles[DaysUntilExpiryRole] = "daysUntilExpiry";
    roles[IsLowStockRole] = "isLowStock";
    roles[SymptomsRole] = "symptoms";
    return roles;
}

void MedicineListModel::setMedicines(const QVariantList &medicines)
{
    beginResetModel();
    m_medicines = medicines;
    endResetModel();
}

QVariantMap MedicineListModel::get(int index) const
{
    if (index < 0 || index >= m_medicines.size()) {
        return QVariantMap();
    }
    return m_medicines[index].toMap();
}

void MedicineListModel::clear()
{
    beginResetModel();
    m_medicines.clear();
    endResetModel();
}
