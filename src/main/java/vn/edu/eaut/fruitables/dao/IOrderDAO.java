package vn.edu.eaut.fruitables.dao;

import vn.edu.eaut.fruitables.model.entity.OrderDetailModel;
import vn.edu.eaut.fruitables.model.entity.OrderModel;
import java.util.List;

public interface IOrderDAO extends GenericDAO<OrderModel> {
    Long saveOrder(OrderModel order);
    void saveOrderDetail(Long orderId, Long productId, Double price, Integer quantity, Double subTotal);
    void saveOrderDetail(Long orderId, Long productId, Double price, Double costPrice, Integer quantity, Double subTotal);
    void saveOrderDetail(Long orderId, Long productId, Double price, Double costPrice, Integer quantity, Double subTotal, Double taxRate);
    List<OrderModel> findAll();
    OrderModel findById(Long id);
    OrderModel findByOrderCode(String orderCode);
    List<OrderModel> findByUserId(Long userId);
    List<OrderModel> findByPhoneOrOrderCode(String phone, String orderCode);
    void updateOrderStatus(Long orderId, String status);
    boolean updateStatusAndRestoreStock(Long orderId, String newStatus);
    boolean updateStatusAndRestoreStock(Long orderId, String newStatus, String cancelReason);
    List<OrderDetailModel> findOrderDetailsByOrderId(Long orderId);
    boolean cancelOrderAndRestoreStock(Long orderId);
    boolean cancelOrderAndRestoreStock(Long orderId, String cancelReason);
    List<OrderModel> searchAndFilterOrders(String keyword, String status, String startDate, String endDate);
    List<OrderModel> findRecentOrdersByPhone(String phone, int limit);
    boolean assignShipper(Long orderId, Long shipperId, String trackingNumber, String estimatedDeliveryTime);
    boolean assignThirdPartyCarrier(Long orderId, String trackingNumber, String estimatedDeliveryTime);
    void updatePaymentStatus(Long orderId, String paymentStatus);
    void populateShipper(OrderModel order);
}