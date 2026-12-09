const prisma = require('../config/db');
const HttpError = require('../utils/httpError');

const {
  listCustomersQuerySchema,
  customerSalesQuerySchema,
} = require('../validators/customer.validators');

// Staff receive only the information needed to identify a customer.
function toCustomerDto(customer, role) {
  const dto = {
    id: customer.id,
    name: customer.name,
    phone: customer.phone,
  };

  if (role === 'ADMIN') {
    dto.address = customer.address;
    dto.createdAt = customer.createdAt;
    dto.updatedAt = customer.updatedAt;
  }

  return dto;
}

// Never access a customer belonging to another business.
async function findOwnCustomer(req) {
  const customer = await prisma.customer.findFirst({
    where: {
      id: req.params.id,
      shopId: req.user.shopId,
    },
  });

  if (!customer) {
    throw new HttpError(404, 'Customer not found');
  }

  return customer;
}

// List and search customers with pagination.
async function list(req, res, next) {
  try {
    const result = listCustomersQuerySchema.safeParse(req.query);

    if (!result.success) {
      throw new HttpError(400, 'Invalid query parameters');
    }

    const { search, page, limit } = result.data;

    const where = {
      shopId: req.user.shopId,
      ...(search && {
        OR: [
          {
            name: {
              contains: search,
              mode: 'insensitive',
            },
          },
          {
            phone: {
              contains: search,
            },
          },
        ],
      }),
    };

    const [customers, total] = await prisma.$transaction([
      prisma.customer.findMany({
        where,
        orderBy: [
          { name: 'asc' },
          { id: 'asc' },
        ],
        skip: (page - 1) * limit,
        take: limit,
      }),
      prisma.customer.count({ where }),
    ]);

    res.status(200).json({
      items: customers.map(
        (customer) => toCustomerDto(customer, req.user.role)
      ),
      page,
      limit,
      total,
    });
  } catch (err) {
    next(err);
  }
}

// Admin and Staff can register customers.
async function create(req, res, next) {
  try {
    const { name, phone, address } = req.body;

    const customer = await prisma.customer.create({
      data: {
        shopId: req.user.shopId,
        name,
        phone: phone || null,
        address: address || null,
      },
    });

    res.status(201).json({
      customer: toCustomerDto(customer, req.user.role),
    });
  } catch (err) {
    next(err);
  }
}

// Retrieve a customer belonging to the current shop.
async function getOne(req, res, next) {
  try {
    const customer = await findOwnCustomer(req);

    res.status(200).json({
      customer: toCustomerDto(customer, req.user.role),
    });
  } catch (err) {
    next(err);
  }
}

// Only Admin can edit customer details.
async function update(req, res, next) {
  try {
    const customer = await findOwnCustomer(req);
    const { name, phone, address } = req.body;

    const updated = await prisma.customer.update({
      where: {
        id: customer.id,
        shopId: req.user.shopId,
      },
      data: {
        name,
        phone: phone === undefined
          ? undefined
          : phone || null,
        address: address === undefined
          ? undefined
          : address || null,
      },
    });

    res.status(200).json({
      customer: toCustomerDto(updated, req.user.role),
    });
  } catch (err) {
    next(err);
  }
}

// Admin can view the customer's linked sales history.
async function getSales(req, res, next) {
  try {
    const customer = await findOwnCustomer(req);

    const result = customerSalesQuerySchema.safeParse(req.query);

    if (!result.success) {
      throw new HttpError(400, 'Invalid query parameters');
    }

    const { page, limit } = result.data;

    const where = {
      shopId: req.user.shopId,
      customerId: customer.id,
    };

    const [sales, total] = await prisma.$transaction([
      prisma.sale.findMany({
        where,
        select: {
          id: true,
          customer: true,
          totalAmount: true,
          discountAmount: true,
          discountRateBps: true,
          paymentMethod: true,
          createdAt: true,
        },
        orderBy: [
          { createdAt: 'desc' },
          { id: 'desc' },
        ],
        skip: (page - 1) * limit,
        take: limit,
      }),
      prisma.sale.count({ where }),
    ]);

    res.status(200).json({
      items: sales.map((sale) => ({
        id: sale.id,
        customer: sale.customer,
        totalAmount: Number(sale.totalAmount),
        discountAmount: Number(sale.discountAmount),
        discountRateBps: sale.discountRateBps,
        discountPercent: sale.discountRateBps == null
          ? null
          : sale.discountRateBps / 100,
        paymentMethod: sale.paymentMethod,
        createdAt: sale.createdAt,
      })),
      page,
      limit,
      total,
    });
  } catch (err) {
    next(err);
  }
}

module.exports = {
  list,
  create,
  getOne,
  update,
  getSales,
};