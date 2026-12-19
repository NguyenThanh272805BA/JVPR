package vn.edu.eaut.fruitables.service.impl;

import vn.edu.eaut.fruitables.dao.IProductDAO;
import vn.edu.eaut.fruitables.dao.impl.ProductDAOImpl;
import vn.edu.eaut.fruitables.model.entity.ProductModel;
import vn.edu.eaut.fruitables.service.IProductService;
import java.util.List;

public class ProductServiceImpl implements IProductService {

    private IProductDAO productDAO;

    public ProductServiceImpl() {
        this.productDAO = new ProductDAOImpl();
    }

    @Override
    public List<ProductModel> findAll() {
        return productDAO.findAll();
    }

    @Override
    public List<ProductModel> findByCategory(Integer categoryId) {
        return productDAO.findByCategory(categoryId);
    }

    @Override
    public List<ProductModel> searchByName(String keyword) {
        return productDAO.searchByName(keyword);
    }

    @Override
    public ProductModel findById(Long id) {
        return productDAO.findById(id);
    }

    @Override
    public List<ProductModel> findTopProducts(int limit) {
        return productDAO.findTopProducts(limit);
    }

    @Override
    public List<ProductModel> filterProducts(String keyword, Integer categoryId, String sortOption) {
        return productDAO.filterProducts(keyword, categoryId, sortOption);
    }

    @Override
    public List<ProductModel> filterProducts(String keyword, Integer categoryId, String sortOption, Double minPrice, Double maxPrice) {
        return productDAO.filterProducts(keyword, categoryId, sortOption, minPrice, maxPrice);
    }

    @Override
    public List<ProductModel> filterProducts(String keyword, Integer categoryId, String sortOption, Double minPrice, Double maxPrice, String originFilter) {
        return productDAO.filterProducts(keyword, categoryId, sortOption, minPrice, maxPrice, originFilter);
    }
    @Override
    public ProductModel save(ProductModel product) {
        Long newId = productDAO.save(product);
        if (newId != null) {
            product.setId(newId);
            return product;
        }
        return null;
    }
    @Override
    public void updateProduct(ProductModel product) {
        productDAO.updateProduct(product);
    }
    @Override
    public List<ProductModel> findFlashSaleProducts(int limit) {
        return productDAO.findFlashSaleProducts(limit);
    }

    @Override
    public List<ProductModel> adminSearchAndFilter(String keyword, Integer categoryId, String status, String stockStatus, String storageType, String sortOption, Double minPrice, Double maxPrice) {
        return productDAO.adminSearchAndFilter(keyword, categoryId, status, stockStatus, storageType, sortOption, minPrice, maxPrice);
    }

    @Override
    public java.util.Map<String, Object> getProductStats() {
        return productDAO.getProductStats();
    }

    @Override
    public boolean deleteProduct(Long id) {
        return productDAO.deleteProduct(id);
    }

    @Override
    public String deleteProductWithResult(Long id) {
        return productDAO.deleteProductWithResult(id);
    }

    @Override
    public boolean toggleProductStatus(Long id) {
        return productDAO.toggleProductStatus(id);
    }
}