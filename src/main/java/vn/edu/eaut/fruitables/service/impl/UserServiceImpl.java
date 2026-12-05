package vn.edu.eaut.fruitables.service.impl;

import vn.edu.eaut.fruitables.dao.IUserDAO;
import vn.edu.eaut.fruitables.dao.impl.UserDAOImpl;
import vn.edu.eaut.fruitables.model.entity.UserModel;
import vn.edu.eaut.fruitables.service.IUserService;
import vn.edu.eaut.fruitables.util.SecurityUtil;

public class UserServiceImpl implements IUserService {

    private IUserDAO userDAO;

    public UserServiceImpl() {
        this.userDAO = new UserDAOImpl();
    }

    @Override
    public UserModel login(String identifier, String password) {
        if (identifier == null || identifier.trim().isEmpty() || password == null) {
            return null;
        }
        UserModel user = userDAO.findByUsernameOrPhoneOrEmail(identifier.trim());
        if (user != null && user.getPasswordHash() != null) {
            String hashInput = SecurityUtil.hashPassword(password);
            if (user.getPasswordHash().equals(hashInput)) {
                return user;
            }
        }
        return null;
    }

    @Override
    public UserModel register(UserModel userModel) {
        String hashedPassword = SecurityUtil.hashPassword(userModel.getPasswordHash());
        userModel.setPasswordHash(hashedPassword);

        Long newId = userDAO.save(userModel);
        if(newId != null) {
            userModel.setId(newId);
            return userModel;
        }
        return null;
    }

    @Override
    public int countAccountsByPhone(String phone) {
        return userDAO.countByPhone(phone);
    }

    @Override
    public boolean isUsernameTaken(String username) {
        return userDAO.existsByUsername(username);
    }

    @Override
    public boolean isEmailTaken(String email) {
        return userDAO.existsByEmail(email);
    }

    @Override
    public UserModel findByEmail(String email) {
        return userDAO.findByEmail(email);
    }

    @Override
    public boolean resetPassword(String email, String rawNewPassword) {
        if (email == null || rawNewPassword == null) return false;
        String hashedPassword = SecurityUtil.hashPassword(rawNewPassword);
        return userDAO.updatePasswordByEmail(email, hashedPassword);
    }
}